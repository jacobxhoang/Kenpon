//
//  ScriptRuntime.swift
//  Yomu
//
//  Runs on-device JavaScript sources in JavaScriptCore: one context for the
//  whole app, a fetch bridge back to URLSession, and a result channel so Swift
//  can await a source function.
//

import Foundation
import JavaScriptCore

struct ScriptError: LocalizedError {
    let message: String

    var errorDescription: String? { message }
}

final class ScriptRuntime {
    struct Descriptor {
        let id: String
        let name: String
        let language: String
    }

    private let context: JSContext
    /// One JavaScript context is shared by every script source, so its calls and bridge
    /// callbacks are serialized: JavaScriptCore is not safe to use from two threads at once.
    private let lock = NSRecursiveLock()
    private var pending: [Int: CheckedContinuation<Any, Error>] = [:]
    private var nextRequestID = 1

    private static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

    init?() {
        guard let context = JSContext() else { return nil }
        self.context = context

        context.exceptionHandler = { _, _ in }

        context.evaluateScript(ScriptPrelude.javaScript)

        if let exception = context.exception {
            context.exception = nil
            AppLog.error(.script, "Source runtime failed to start: \(exception.toString() ?? "")")
            return nil
        }

        installBridges()
    }

    // MARK: - Bridges

    private func installBridges() {
        let fetch: @convention(block) (String, String, String, String, Int) -> Void = { [weak self] url, method, headers, body, requestID in
            self?.startRequest(url: url, method: method, headersJSON: headers, body: body, requestID: requestID)
        }
        context.setObject(fetch, forKeyedSubscript: "__nativeFetch" as NSString)

        let done: @convention(block) (Int, Bool, String) -> Void = { [weak self] requestID, ok, payload in
            self?.finish(requestID: requestID, ok: ok, payload: payload)
        }
        context.setObject(done, forKeyedSubscript: "__nativeDone" as NSString)

        let log: @convention(block) (String) -> Void = { message in
            AppLog.debug(.script, "JS: \(message)")
        }
        context.setObject(log, forKeyedSubscript: "__nativeLog" as NSString)
    }

    // MARK: - Loading a source

    func load(sourceCode: String) throws -> Descriptor {
        lock.lock()
        defer { lock.unlock() }
        let bootstrap = """
        (function () {
            var value = (function () {
                \(sourceCode)
                ;return (typeof source !== 'undefined' && source) ? source : null;
            })();
            if (!value) throw new Error('This file does not define a source. End it with: const source = { … }');
            if (!value.id) throw new Error('The source needs an id.');
            __sources[value.id] = value;
            return JSON.stringify({ id: value.id, name: value.name || value.id, lang: value.lang || '' });
        })()
        """

        let result = context.evaluateScript(bootstrap)

        if let exception = context.exception {
            let message = exception.toString() ?? "The source could not be loaded."
            context.exception = nil
            AppLog.error(.script, "Could not load the JavaScript source: \(message)")
            throw ScriptError(message: message)
        }

        guard
            let json = result?.toString(),
            let data = json.data(using: .utf8),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let id = object["id"] as? String
        else {
            AppLog.error(.script, "The JavaScript source did not say its id.")
            throw ScriptError(message: "The source could not be loaded.")
        }

        let descriptor = Descriptor(
            id: id,
            name: object["name"] as? String ?? id,
            language: object["lang"] as? String ?? ""
        )
        AppLog.info(.script, "Loaded JavaScript source \(descriptor.name) (\(descriptor.id))")
        return descriptor
    }

    // MARK: - Calling a source

    func invoke(sourceID: String, function: String, arguments: [Any]) async throws -> Any {
        lock.lock()
        let invoke = context.objectForKeyedSubscript("__invoke")
        let requestID = nextRequestID
        nextRequestID += 1
        lock.unlock()
        guard let invoke else {
            throw ScriptError(message: "The source runtime is not ready.")
        }

        let argumentsJSON: String
        if let data = try? JSONSerialization.data(withJSONObject: arguments, options: [.fragmentsAllowed]) {
            argumentsJSON = String(data: data, encoding: .utf8) ?? "[]"
        } else {
            argumentsJSON = "[]"
        }

        // A source that never answers should not hang the screen forever.
        DispatchQueue.main.asyncAfter(deadline: .now() + 45) { [weak self] in
            self?.finish(requestID: requestID, ok: false, payload: "The source took too long to answer.")
        }

        let started = Date()
        AppLog.debug(.script, "Calling \(function) on \(sourceID) (request \(requestID))")
        do {
            let value: Any = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Any, Error>) in
                lock.lock()
                pending[requestID] = continuation
                invoke.call(withArguments: [sourceID, function, argumentsJSON, requestID])
                lock.unlock()
            }
            AppLog.debug(.script, "Call \(function) on \(sourceID) finished in \(AppLog.elapsed(since: started))")
            return value
        } catch {
            AppLog.error(.script, "Call \(function) on \(sourceID) failed after \(AppLog.elapsed(since: started)): \(error.localizedDescription)")
            throw error
        }
    }

    private func finish(requestID: Int, ok: Bool, payload: String) {
        lock.lock()
        let continuation = pending.removeValue(forKey: requestID)
        lock.unlock()
        guard let continuation else { return }

        guard ok else {
            continuation.resume(throwing: ScriptError(message: payload))
            return
        }

        let data = Data(payload.utf8)
        if let value = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) {
            continuation.resume(returning: value)
        } else {
            continuation.resume(throwing: ScriptError(message: "The source returned a value that could not be read."))
        }
    }

    // MARK: - Fetching

    private func startRequest(url: String, method: String, headersJSON: String, body: String, requestID: Int) {
        guard let target = URL(string: url) else {
            AppLog.error(.script, "JS fetch got a bad URL: \(url)")
            resolve(requestID: requestID, status: 0, body: "Not a valid URL: \(url)")
            return
        }

        let started = Date()
        let httpMethod = method.isEmpty ? "GET" : method
        AppLog.debug(.script, "JS fetch \(httpMethod) \(url)")
        var request = URLRequest(url: target)
        request.httpMethod = httpMethod
        request.timeoutInterval = 30

        if let data = headersJSON.data(using: .utf8),
           let headers = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            for (key, value) in headers {
                if let text = value as? String {
                    request.setValue(text, forHTTPHeaderField: key)
                }
            }
        }

        if !body.isEmpty {
            request.httpBody = body.data(using: .utf8)
        }

        if request.value(forHTTPHeaderField: "User-Agent") == nil {
            request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        }

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            let took = AppLog.elapsed(since: started)
            if let error {
                AppLog.error(.script, "JS fetch \(httpMethod) \(url) failed after \(took): \(error.localizedDescription)")
            } else if status >= 400 {
                AppLog.warning(.script, "JS fetch \(httpMethod) \(url) answered \(status) in \(took)")
            } else {
                AppLog.debug(.script, "JS fetch \(httpMethod) \(url) answered \(status) in \(took) (\(data?.count ?? 0) bytes)")
            }

            var text = ""
            if let data {
                text = String(data: data, encoding: .utf8)
                    ?? String(data: data, encoding: .isoLatin1)
                    ?? ""
            } else if let error {
                text = error.localizedDescription
            }

            DispatchQueue.main.async {
                self?.resolve(requestID: requestID, status: status, body: text)
            }
        }.resume()
    }

    private func resolve(requestID: Int, status: Int, body: String) {
        lock.lock()
        defer { lock.unlock() }
        guard let resolve = context.objectForKeyedSubscript("__resolveFetch") else { return }

        resolve.call(withArguments: [requestID, status, body])

        // Nudge the promise job queue so a suspended async source resumes now,
        // rather than on the next unrelated call into this context.
        context.evaluateScript("void 0")
    }
}
