//
//  StandInsSweepCoverage.swift
//  Tachidoku
//
//  The library edges a sweep of every published extension still finds: Android
//  package and view calls, OkHttp cache and url helpers, EC keys and trust
//  managers, jsoup attributes, the remaining serializers, and a few Kotlin and
//  java.time calls.
//

import Foundation
import CryptoKit
import CommonCrypto

// MARK: - Payloads

final class NativeSweepJsoupAttributes {
    var entries: [(String, String)]

    init(_ entries: [(String, String)] = []) {
        self.entries = entries
    }
}

final class NativeSweepKeyMaterial {
    var data: Data
    var point: NativeECPoint?

    init(data: Data = Data(), point: NativeECPoint? = nil) {
        self.data = data
        self.point = point
    }
}

final class NativeSweepKeyAgreement {
    var privateKey: P256.KeyAgreement.PrivateKey?
    var secret = Data()
}

final class NativeSweepEllipticCurve {
    let curveName: String

    init(curveName: String) {
        self.curveName = curveName
    }
}

final class NativeSweepECParameterSpec {
    let curveName: String

    init(curveName: String) {
        self.curveName = curveName
    }
}

final class NativeSweepPBEKeySpec {
    var password: Data
    var salt: Data
    var iterations: Int
    var keyLength: Int

    init(password: Data, salt: Data = Data(), iterations: Int = 0, keyLength: Int = 0) {
        self.password = password
        self.salt = salt
        self.iterations = iterations
        self.keyLength = keyLength
    }
}

final class NativeSweepTripleSerializer {
    let first: UInt32
    let second: UInt32
    let third: UInt32

    init(first: UInt32, second: UInt32, third: UInt32) {
        self.first = first
        self.second = second
        self.third = third
    }
}

final class NativeSweepReferenceArraySerializer {
    let elementSerializer: UInt32
    let elementClass: String

    init(elementSerializer: UInt32, elementClass: String) {
        self.elementSerializer = elementSerializer
        self.elementClass = elementClass
    }
}

final class NativeSweepSealedSerializer {
    let serializers: [UInt32]

    init(serializers: [UInt32]) {
        self.serializers = serializers
    }
}

final class NativeSweepHexFormatBuilder {
    var upperCase = false
    var digits = ""
    var prefix = ""
    var suffix = ""
}

final class NativeSweepHttpException {
    let code: Int32
    let message: String

    init(code: Int32, message: String) {
        self.code = code
        self.message = message
    }
}

final class NativeSweepTorrentInfo {
    let url: String
    let name: String

    init(url: String, name: String) {
        self.url = url
        self.name = name
    }
}

final class NativeSweepReflectField {
    let owner: String
    let name: String

    init(owner: String, name: String) {
        self.owner = owner
        self.name = name
    }
}

extension VirtualMachine {
    func sweepCharPassword(_ handle: UInt32) -> Data {
        javaCharArray(handle).data(using: .utf8) ?? Data()
    }

    func sweepCurveConstants(_ name: String) -> (p: NativeBigInteger, a: NativeBigInteger, b: NativeBigInteger, order: NativeBigInteger, gx: NativeBigInteger, gy: NativeBigInteger) {
        func big(_ hex: String) -> NativeBigInteger {
            NativeBigInteger(text: hex, radix: 16) ?? NativeBigInteger()
        }
        // P-256 is what Mihon extensions use for EC keys; other names fall back to it.
        return (
            big("FFFFFFFF00000001000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFF"),
            big("FFFFFFFF00000001000000000000000000000000FFFFFFFFFFFFFFFFFFFFFFFC"),
            big("5AC635D8AA3A93E7B3EBBD55769886BC651D06B0CC53B0F63BCE3C3E27D2604B"),
            big("FFFFFFFF00000000FFFFFFFFFFFFFFFFBCE6FAADA7179E84F3B9CAC2FC632551"),
            big("6B17D1F2E12C4247F8BCE6E563A440F277037D812DEB33A0F4A13945D898C296"),
            big("4FE342E2FE1A7F9B8EE7EB4A7C0F9E162BCE33576B315ECECBB6406837BF51F5")
        )
    }

    func installSweepCoverageStandIns() {
        installSweepSupertypeLinks()
        installSweepAndroidStandIns()
        installSweepOkHttpStandIns()
        installSweepSecurityStandIns()
        installSweepJsoupStandIns()
        installSweepSerializationStandIns()
        installSweepKotlinAndTimeStandIns()
        installSweepUtilityStandIns()
    }

    // MARK: - Supertype links

    private func installSweepSupertypeLinks() {
        // Android views and contexts inherit from the framework classes their stand-ins are
        // registered on, so a call made through the base class finds them.
        Self.librarySupertypes["android.view.ViewGroup"] = ["android.view.View"]
        for owner in [
            "android.widget.TextView", "android.widget.ImageView", "android.widget.ProgressBar",
            "android.widget.Button", "android.widget.CheckBox", "android.widget.Switch",
            "android.widget.ImageButton", "android.widget.EditText",
        ] {
            Self.librarySupertypes[owner] = ["android.view.View"]
        }
        for owner in [
            "android.widget.FrameLayout", "android.widget.LinearLayout",
            "android.widget.AbsoluteLayout", "android.widget.RelativeLayout",
            "android.webkit.WebView", "android.widget.ScrollView",
            "android.widget.HorizontalScrollView", "android.widget.Toolbar",
        ] {
            Self.librarySupertypes[owner] = ["android.view.ViewGroup"]
        }
        for owner in ["android.app.Activity", "android.app.Service", "android.app.Application"] {
            if Self.librarySupertypes[owner] == nil {
                Self.librarySupertypes[owner] = ["android.content.Context"]
            }
        }

        // Library enums answer name(), ordinal() and getValue() through java.lang.Enum.
        for owner in [
            "java.time.DayOfWeek", "java.time.Month", "java.time.temporal.ChronoUnit",
            "java.util.concurrent.TimeUnit", "java.math.RoundingMode",
            "java.nio.file.FileVisitResult", "android.webkit.ConsoleMessage$MessageLevel",
            "android.graphics.Bitmap$Config", "android.graphics.Paint$Style",
            "android.text.Layout$Alignment", "okhttp3.Protocol", "okhttp3.TlsVersion",
            "kotlinx.serialization.protobuf.ProtoIntegerType", "kotlin.text.CharCategory",
            "fi.iki.elonen.NanoHTTPD$Method", "java.util.concurrent.TimeUnit",
        ] {
            Self.librarySupertypes[owner] = ["java.lang.Enum"]
        }
        Self.librarySupertypes["java.time.temporal.ChronoUnit"] = [
            "java.lang.Enum", "java.time.temporal.TemporalUnit",
        ]

        // Collections and jsoup nodes.
        Self.librarySupertypes["java.util.AbstractList"] = ["java.util.List", "java.util.Collection", "java.lang.Iterable"]
        Self.librarySupertypes["java.util.AbstractCollection"] = ["java.util.Collection", "java.lang.Iterable"]
        Self.librarySupertypes["java.util.AbstractMap"] = ["java.util.Map"]
        Self.librarySupertypes["java.util.Vector"] = ["java.util.AbstractList", "java.util.List", "java.util.Collection"]
        Self.librarySupertypes["java.util.Stack"] = ["java.util.Vector", "java.util.List"]
        Self.librarySupertypes["java.util.Properties"] = ["java.util.Hashtable", "java.util.Map"]
        Self.librarySupertypes["java.util.Hashtable"] = ["java.util.Map"]
        Self.librarySupertypes["org.jsoup.nodes.Node"] = []
        Self.librarySupertypes["org.jsoup.nodes.Element"] = ["org.jsoup.nodes.Node"]
        Self.librarySupertypes["org.jsoup.nodes.Document"] = ["org.jsoup.nodes.Element", "org.jsoup.nodes.Node"]
        Self.librarySupertypes["org.jsoup.nodes.TextNode"] = ["org.jsoup.nodes.Node"]
        Self.librarySupertypes["org.jsoup.select.Elements"] = ["java.util.ArrayList", "java.util.List", "java.util.Collection", "java.lang.Iterable"]
        Self.librarySupertypes["org.jsoup.nodes.Attributes"] = ["java.lang.Iterable"]

        // Keys and comparators.
        Self.librarySupertypes["java.security.Key"] = []
        Self.librarySupertypes["java.security.PublicKey"] = ["java.security.Key"]
        Self.librarySupertypes["java.security.PrivateKey"] = ["java.security.Key"]
        Self.librarySupertypes["java.security.interfaces.ECPublicKey"] = ["java.security.PublicKey", "java.security.Key"]
        Self.librarySupertypes["java.security.interfaces.ECPrivateKey"] = ["java.security.PrivateKey", "java.security.Key"]
        Self.librarySupertypes["javax.crypto.SecretKey"] = ["java.security.Key"]
        Self.librarySupertypes["javax.crypto.spec.SecretKeySpec"] = ["javax.crypto.SecretKey", "java.security.Key"]
        Self.librarySupertypes["yomu.ReversedComparator"] = ["java.util.Comparator"]
        Self.librarySupertypes["android.icu.text.RuleBasedCollator"] = ["android.icu.text.Collator", "java.text.Collator"]
        Self.librarySupertypes["kotlin.io.encoding.Base64"] = []
        Self.librarySupertypes["kotlin.io.encoding.Base64$Default"] = ["kotlin.io.encoding.Base64"]

        // Serialization: a decoder and a collection serializer answer for the
        // interfaces they implement in the host library.
        Self.librarySupertypes["kotlinx.serialization.SerializationStrategy"] = []
        Self.librarySupertypes["kotlinx.serialization.DeserializationStrategy"] = []
        Self.librarySupertypes["kotlinx.serialization.KSerializer"] = [
            "kotlinx.serialization.SerializationStrategy",
            "kotlinx.serialization.DeserializationStrategy",
        ]
        Self.librarySupertypes["kotlinx.serialization.encoding.Decoder"] = []
        Self.librarySupertypes["kotlinx.serialization.encoding.CompositeDecoder"] = []
        Self.librarySupertypes["kotlinx.serialization.encoding.Encoder"] = []
        Self.librarySupertypes["kotlinx.serialization.encoding.CompositeEncoder"] = []
        Self.librarySupertypes["kotlinx.serialization.encoding.AbstractDecoder"] = [
            "kotlinx.serialization.encoding.Decoder",
            "kotlinx.serialization.encoding.CompositeDecoder",
        ]
        Self.librarySupertypes["kotlinx.serialization.encoding.AbstractEncoder"] = [
            "kotlinx.serialization.encoding.Encoder",
            "kotlinx.serialization.encoding.CompositeEncoder",
        ]
        Self.librarySupertypes["kotlinx.serialization.internal.GeneratedSerializer"] = [
            "kotlinx.serialization.KSerializer",
        ]
        Self.librarySupertypes["kotlinx.serialization.descriptors.SerialKind"] = []
        Self.librarySupertypes["kotlinx.serialization.descriptors.StructureKind"] = [
            "kotlinx.serialization.descriptors.SerialKind",
        ]
        for suffix in ["CLASS", "OBJECT", "LIST", "MAP"] {
            Self.librarySupertypes["kotlinx.serialization.descriptors.StructureKind$" + suffix] = [
                "kotlinx.serialization.descriptors.StructureKind",
                "kotlinx.serialization.descriptors.SerialKind",
            ]
        }
        Self.librarySupertypes["kotlinx.serialization.descriptors.PrimitiveKind"] = [
            "kotlinx.serialization.descriptors.SerialKind",
        ]
        for suffix in ["BOOLEAN", "BYTE", "CHAR", "SHORT", "INT", "FLOAT", "LONG", "DOUBLE", "STRING"] {
            Self.librarySupertypes["kotlinx.serialization.descriptors.PrimitiveKind$" + suffix] = [
                "kotlinx.serialization.descriptors.PrimitiveKind",
                "kotlinx.serialization.descriptors.SerialKind",
            ]
        }
        Self.librarySupertypes["kotlinx.serialization.internal.AbstractCollectionSerializer"] = [
            "kotlinx.serialization.KSerializer",
        ]
        for owner in [
            "ArrayListSerializer", "LinkedHashSetSerializer", "HashSetSerializer",
            "LinkedHashMapSerializer", "HashMapSerializer",
        ] {
            Self.librarySupertypes["kotlinx.serialization.internal." + owner] = [
                "kotlinx.serialization.internal.AbstractCollectionSerializer",
                "kotlinx.serialization.KSerializer",
            ]
        }
        for owner in [
            "ReferenceArraySerializer", "PairSerializer", "TripleSerializer",
            "EnumSerializer", "ObjectSerializer", "SealedClassSerializer",
            "StringSerializer", "IntSerializer", "LongSerializer", "DoubleSerializer",
            "FloatSerializer", "BooleanSerializer", "ShortSerializer", "ByteSerializer",
            "CharSerializer", "UnitSerializer", "ByteArraySerializer",
        ] {
            Self.librarySupertypes["kotlinx.serialization.internal." + owner] = [
                "kotlinx.serialization.KSerializer",
            ]
        }
    }

    // MARK: - Android

    private func installSweepAndroidStandIns() {
        register("android.content.pm.PackageManager.getPackageInfo(Ljava/lang/String;I)Landroid/content/pm/PackageInfo;") { vm, args in
            .object(vm.sweepPackageInfo(vm, packageName: vm.text(args, 1)))
        }

        for owner in [
            "android.content.Context", "android.content.ContextWrapper", "android.app.Application",
            "android.app.Activity", "android.app.Service",
        ] {
            register("\(owner).getApplicationInfo()Landroid/content/pm/ApplicationInfo;") { vm, _ in
                let info = vm.runtimeInstance("android.content.pm.ApplicationInfo")
                vm.sweepSetString(vm, info, "packageName", "tachidoku")
                vm.sweepSetInt(vm, info, "targetSdkVersion", 34)
                vm.sweepSetInt(vm, info, "minSdkVersion", 24)
                vm.sweepSetString(vm, info, "name", "Tachidoku")
                return .object(info)
            }
        }
        register("android.content.pm.PackageInfo.<init>()V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("PackageInfo.<init>") }
            return .void
        }
        register("android.content.pm.ApplicationInfo.<init>()V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("ApplicationInfo.<init>") }
            return .void
        }

        register("android.icu.text.RuleBasedCollator.setStrength(I)V") { _, _ in .void }
        register("android.icu.text.Collator.setStrength(I)V") { _, _ in .void }
        register("android.icu.text.RuleBasedCollator.setNumericCollation(Z)V") { _, _ in .void }
        register("android.icu.text.Collator.setNumericCollation(Z)V") { _, _ in .void }
        register("android.icu.text.RuleBasedCollator.freeze()Landroid/icu/text/Collator;") { vm, args in
            .object(vm.handle(args, 0))
        }
        register("android.icu.text.Collator.freeze()Landroid/icu/text/Collator;") { vm, args in
            .object(vm.handle(args, 0))
        }
        for descriptor in ["()Landroid/icu/text/Collator;", "(Ljava/util/Locale;)Landroid/icu/text/Collator;"] {
            register("android.icu.text.Collator.getInstance\(descriptor)") { vm, _ in
                .object(vm.allocateForeign("android.icu.text.RuleBasedCollator", NSNull()))
            }
        }
        register("android.icu.text.RuleBasedCollator.compare(Ljava/lang/String;Ljava/lang/String;)I") { vm, args in
            .int(vm.javaCompare(vm.text(args, 1), vm.text(args, 2)))
        }
        register("android.icu.text.Collator.compare(Ljava/lang/String;Ljava/lang/String;)I") { vm, args in
            .int(vm.javaCompare(vm.text(args, 1), vm.text(args, 2)))
        }

        register("java.io.File.setLastModified(J)Z") { vm, args in
            let path = vm.payload(at: vm.handle(args, 0), as: NativeFile.self)?.path ?? ""
            let date = Date(timeIntervalSince1970: Double(vm.long(args, 1)) / 1000)
            do {
                try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: path)
                return .int(1)
            } catch {
                return .int(0)
            }
        }
    }

    private func sweepPackageInfo(_ vm: VirtualMachine, packageName: String) -> UInt32 {
        let info = vm.runtimeInstance("android.content.pm.PackageInfo")
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.20.0"
        let name = packageName.isEmpty ? "tachidoku" : packageName
        sweepSetString(vm, info, "packageName", name)
        sweepSetString(vm, info, "versionName", version)
        sweepSetInt(vm, info, "versionCode", 1)
        let application = vm.runtimeInstance("android.content.pm.ApplicationInfo")
        sweepSetString(vm, application, "packageName", name)
        sweepSetInt(vm, application, "targetSdkVersion", 34)
        sweepSetString(vm, application, "name", "Tachidoku")
        if let index = vm.fieldReferenceIndex(owner: "android.content.pm.PackageInfo", name: "applicationInfo") {
            try? vm.setField(index, on: info, to: application)
        }
        return info
    }

    private func sweepSetString(_ vm: VirtualMachine, _ handle: UInt32, _ field: String, _ value: String) {
        guard let index = vm.fieldReferenceIndex(owner: vm.sweepClassName(of: handle), name: field) else { return }
        try? vm.setField(index, on: handle, to: vm.stringHandle(value))
    }

    private func sweepSetInt(_ vm: VirtualMachine, _ handle: UInt32, _ field: String, _ value: Int32) {
        guard let index = vm.fieldReferenceIndex(owner: vm.sweepClassName(of: handle), name: field) else { return }
        try? vm.setField(index, on: handle, to: vm.boxedInt(value))
    }

    private func sweepClassName(of handle: UInt32) -> String {
        if case .instance(let instance)? = object(at: handle) { return instance.className }
        return ""
    }

    /// Finds a buffered source held inside an object the package built, such as
    /// the lexer a streaming JSON decoder wraps, for the decoder stand-ins.
    func sweepFindSource(in handle: UInt32, depth: Int = 0) -> NativeSource? {
        guard handle != 0, depth < 6 else { return nil }
        if let source = payload(at: handle, as: NativeSource.self) { return source }
        guard case .instance(let instance)? = object(at: handle) else { return nil }
        for word in instance.fields.allValues {
            let child = UInt32(truncatingIfNeeded: word)
            if child == 0 || child == handle { continue }
            if let found = sweepFindSource(in: child, depth: depth + 1) { return found }
        }
        return nil
    }

    // MARK: - OkHttp

    private func installSweepOkHttpStandIns() {
        let cacheBuilder = "okhttp3.CacheControl$Builder"
        register("\(cacheBuilder).maxStale-LRDsOJo(J)Lokhttp3/CacheControl$Builder;") { vm, args in
            .object(vm.handle(args, 0))
        }
        register("\(cacheBuilder).maxStale(ILjava/util/concurrent/TimeUnit;)Lokhttp3/CacheControl$Builder;") { vm, args in
            .object(vm.handle(args, 0))
        }
        register("okhttp3.OkHttpClient.x509TrustManager()Ljavax/net/ssl/X509TrustManager;") { vm, _ in
            .object(vm.allocateForeign("javax.net.ssl.X509TrustManager", NSNull()))
        }
        register("okhttp3.MultipartBody$Builder.setType(Lokhttp3/MediaType;)Lokhttp3/MultipartBody$Builder;") { vm, args in
            .object(vm.handle(args, 0))
        }
        register("okhttp3.MultipartBody$Builder.<init>(Ljava/lang/String;ILkotlin/jvm/internal/DefaultConstructorMarker;)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("MultipartBody.Builder.<init>") }
            vm.foreign[vm.handle(args, 0)] = NativeMultipartBuilder()
            return .void
        }
        register("okhttp3.MultipartBody$Builder.addFormDataPart(Ljava/lang/String;Ljava/lang/String;)Lokhttp3/MultipartBody$Builder;") { vm, args in
            guard let builder = vm.payload(at: vm.handle(args, 0), as: NativeMultipartBuilder.self) else {
                throw InterpreterError.malformed("MultipartBody.Builder.addFormDataPart")
            }
            builder.parts.append((vm.text(args, 1), nil, vm.text(args, 2), nil, nil))
            return .object(vm.handle(args, 0))
        }
        register("okhttp3.MultipartBody$Builder.addFormDataPart(Ljava/lang/String;Ljava/lang/String;Lokhttp3/RequestBody;)Lokhttp3/MultipartBody$Builder;") { vm, args in
            guard let builder = vm.payload(at: vm.handle(args, 0), as: NativeMultipartBuilder.self) else {
                throw InterpreterError.malformed("MultipartBody.Builder.addFormDataPart")
            }
            let pieces = vm.requestBodyPieces(vm.handle(args, 3))
            builder.parts.append((vm.text(args, 1), vm.text(args, 2), nil, pieces?.data ?? Data(), pieces?.contentType))
            return .object(vm.handle(args, 0))
        }
        register("okhttp3.MultipartBody$Builder.build()Lokhttp3/MultipartBody;") { vm, args in
            guard let builder = vm.payload(at: vm.handle(args, 0), as: NativeMultipartBuilder.self) else {
                throw InterpreterError.malformed("MultipartBody.Builder.build")
            }
            var body = Data()
            for part in builder.parts {
                body.append(Data("--\(builder.boundary)\r\n".utf8))
                var disposition = "Content-Disposition: form-data; name=\"\(part.name)\""
                if let filename = part.filename { disposition += "; filename=\"\(filename)\"" }
                body.append(Data((disposition + "\r\n").utf8))
                if let contentType = part.contentType {
                    body.append(Data("Content-Type: \(contentType)\r\n".utf8))
                }
                body.append(Data("\r\n".utf8))
                if let data = part.data {
                    body.append(data)
                } else if let value = part.value {
                    body.append(Data(value.utf8))
                }
                body.append(Data("\r\n".utf8))
            }
            body.append(Data("--\(builder.boundary)--\r\n".utf8))
            return .object(vm.allocateForeign(
                "okhttp3.MultipartBody",
                NativeRequestBody(body, contentType: "multipart/form-data; boundary=\(builder.boundary)")
            ))
        }

        let url = "okhttp3.HttpUrl"
        register("\(url).queryParameterValues(Ljava/lang/String;)Ljava/util/List;") { vm, args in
            let target = try vm.url(args, 0, "HttpUrl.queryParameterValues")
            let name = vm.text(args, 1)
            return .object(vm.listHandle(target.query.filter { $0.0 == name }.map { vm.stringHandle($0.1) }))
        }
        register("\(url).querySize()I") { vm, args in
            .int(Int32(try vm.url(args, 0, "HttpUrl.querySize").query.count))
        }
        register("\(url).newBuilder(Ljava/lang/String;)Lokhttp3/HttpUrl$Builder;") { vm, args in
            let text = vm.text(args, 0)
            let parsed = NativeHttpUrl(text) ?? NativeHttpUrl("https://example.com")!
            return .object(vm.allocateForeign("okhttp3.HttpUrl$Builder", parsed))
        }
        register("okhttp3.HttpUrl$Builder.setEncodedPathSegment(ILjava/lang/String;)Lokhttp3/HttpUrl$Builder;") { vm, args in
            let builder = try vm.url(args, 0, "HttpUrl.Builder.setEncodedPathSegment")
            let index = Int(vm.int(args, 1))
            let value = vm.text(args, 2)
            let decoded = value.removingPercentEncoding ?? value
            if index >= 0 {
                while builder.segments.count <= index { builder.segments.append("") }
                builder.segments[index] = decoded
            }
            return .object(vm.handle(args, 0))
        }

        register("okhttp3.Headers.toMultimap()Ljava/util/Map;") { vm, args in
            let headers = try vm.headers(args, 0, "Headers.toMultimap")
            let map = NativeMap()
            var grouped: [String: [String]] = [:]
            var order: [String] = []
            for (name, value) in headers.entries {
                let key = name.lowercased()
                if grouped[key] == nil { order.append(key) }
                grouped[key, default: []].append(value)
            }
            for key in order {
                let values = (grouped[key] ?? []).map { vm.stringHandle($0) }
                map.entries[key] = vm.listHandle(values)
            }
            return .object(vm.allocateForeign("java.util.LinkedHashMap", map))
        }
        register("okhttp3.Headers.getDate(Ljava/lang/String;)Ljava/util/Date;") { vm, args in
            let headers = try vm.headers(args, 0, "Headers.getDate")
            guard let raw = headers.value(vm.text(args, 1)), !raw.isEmpty else { return .object(0) }
            let formats = [
                "EEE, dd MMM yyyy HH:mm:ss zzz", "EEEE, dd-MMM-yy HH:mm:ss zzz",
                "EEE MMM d HH:mm:ss yyyy",
            ]
            for pattern in formats {
                let formatter = DateFormatter()
                formatter.locale = Locale(identifier: "en_US_POSIX")
                formatter.timeZone = TimeZone(identifier: "GMT")
                formatter.dateFormat = pattern
                if let date = formatter.date(from: raw) {
                    let millis = javaInt64((date.timeIntervalSince1970 * 1000).rounded())
                    return .object(vm.allocateForeign("java.util.Date", NativeDate(millis: millis)))
                }
            }
            return .object(0)
        }
        register("okio.ByteString.base64Url()Ljava/lang/String;") { vm, args in
            let data = vm.payload(at: vm.handle(args, 0), as: NativeSource.self)?.data ?? Data()
            return .object(vm.stringHandle(sweepBase64(data, urlSafe: true)))
        }
        register("okio.ByteString.toByteArray()[B") { vm, args in
            let data = vm.payload(at: vm.handle(args, 0), as: NativeSource.self)?.data ?? Data()
            return .object(vm.byteArray(data))
        }
    }

    // MARK: - Security and crypto

    private func installSweepSecurityStandIns() {
        register("java.lang.reflect.Field.get(Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
            if let field = vm.payload(at: vm.handle(args, 0), as: NativeSweepReflectField.self),
               field.name == "theUnsafe" {
                return .object(vm.allocateForeign("sun.misc.Unsafe", NSNull()))
            }
            return .object(0)
        }
        register("sun.misc.Unsafe.objectFieldOffset(Ljava/lang/reflect/Field;)J") { vm, args in
            if let field = vm.payload(at: vm.handle(args, 1), as: NativeSweepReflectField.self),
               let index = vm.fieldReferenceIndex(owner: field.owner, name: field.name) {
                return .long(Int64(index))
            }
            let raw = vm.payload(at: vm.handle(args, 1), as: NativeSweepReflectField.self)
            let key = "\(raw?.owner ?? "").\(raw?.name ?? "")"
            var hash: Int64 = 5381
            for byte in key.utf8 { hash = (hash &* 33) &+ Int64(byte) }
            return .long(-1_000_000 - abs(hash % 1_000_000))
        }
        register("sun.misc.Unsafe.getObjectVolatile(Ljava/lang/Object;J)Ljava/lang/Object;") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .object(0) }
            return .object(UInt32(truncatingIfNeeded: instance.fields[Int(vm.long(args, 2))] ?? 0))
        }
        register("sun.misc.Unsafe.putObjectVolatile(Ljava/lang/Object;JLjava/lang/Object;)V") { vm, args in
            if case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) {
                instance.fields[Int(vm.long(args, 2))] = UInt64(vm.handle(args, 3))
            }
            return .void
        }
        register("sun.misc.Unsafe.compareAndSwapObject(Ljava/lang/Object;JLjava/lang/Object;Ljava/lang/Object;)Z") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .int(0) }
            let slot = Int(vm.long(args, 2))
            let current = UInt32(truncatingIfNeeded: instance.fields[slot] ?? 0)
            guard current == vm.handle(args, 3) else { return .int(0) }
            instance.fields[slot] = UInt64(vm.handle(args, 4))
            return .int(1)
        }
        register("sun.misc.Unsafe.getAndSetObject(Ljava/lang/Object;JLjava/lang/Object;)Ljava/lang/Object;") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .object(0) }
            let slot = Int(vm.long(args, 2))
            let previous = UInt32(truncatingIfNeeded: instance.fields[slot] ?? 0)
            instance.fields[slot] = UInt64(vm.handle(args, 3))
            return .object(previous)
        }
        register("sun.misc.Unsafe.getIntVolatile(Ljava/lang/Object;J)I") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .int(0) }
            return .int(Int32(truncatingIfNeeded: instance.fields[Int(vm.long(args, 2))] ?? 0))
        }
        register("sun.misc.Unsafe.putIntVolatile(Ljava/lang/Object;JI)V") { vm, args in
            if case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) {
                let slot = Int(vm.long(args, 2))
                let old = instance.fields[slot] ?? 0
                instance.fields[slot] = (old & ~UInt64(UInt32.max)) | UInt64(UInt32(bitPattern: vm.int(args, 4)))
            }
            return .void
        }
        register("sun.misc.Unsafe.compareAndSwapInt(Ljava/lang/Object;JII)Z") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .int(0) }
            let slot = Int(vm.long(args, 2))
            let old = instance.fields[slot] ?? 0
            let current = Int32(truncatingIfNeeded: old)
            guard current == vm.int(args, 4) else { return .int(0) }
            instance.fields[slot] = (old & ~UInt64(UInt32.max)) | UInt64(UInt32(bitPattern: vm.int(args, 5)))
            return .int(1)
        }
        register("sun.misc.Unsafe.getLongVolatile(Ljava/lang/Object;J)J") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .long(0) }
            return .long(Int64(bitPattern: instance.fields[Int(vm.long(args, 2))] ?? 0))
        }
        register("sun.misc.Unsafe.putLongVolatile(Ljava/lang/Object;JJ)V") { vm, args in
            if case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) {
                instance.fields[Int(vm.long(args, 2))] = UInt64(bitPattern: vm.long(args, 4))
            }
            return .void
        }
        register("sun.misc.Unsafe.compareAndSwapLong(Ljava/lang/Object;JJJ)Z") { vm, args in
            guard case .instance(let instance)? = vm.object(at: vm.handle(args, 0)) else { return .int(0) }
            let slot = Int(vm.long(args, 2))
            let current = Int64(bitPattern: instance.fields[slot] ?? 0)
            guard current == vm.long(args, 4) else { return .int(0) }
            instance.fields[slot] = UInt64(bitPattern: vm.long(args, 6))
            return .int(1)
        }
        register("java.security.spec.ECParameterSpec.<init>(Ljava/security/spec/EllipticCurve;Ljava/security/spec/ECPoint;Ljava/math/BigInteger;I)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("ECParameterSpec.<init>") }
            let curve = vm.payload(at: vm.handle(args, 1), as: NativeSweepEllipticCurve.self)?.curveName ?? "secp256r1"
            vm.foreign[vm.handle(args, 0)] = NativeSweepECParameterSpec(curveName: curve)
            return .void
        }
        register("java.security.spec.ECParameterSpec.getCurve()Ljava/security/spec/EllipticCurve;") { vm, args in
            let name = vm.payload(at: vm.handle(args, 0), as: NativeSweepECParameterSpec.self)?.curveName ?? "secp256r1"
            return .object(vm.allocateForeign("java.security.spec.EllipticCurve", NativeSweepEllipticCurve(curveName: name)))
        }
        register("java.security.spec.ECParameterSpec.getOrder()Ljava/math/BigInteger;") { vm, args in
            let name = vm.payload(at: vm.handle(args, 0), as: NativeSweepECParameterSpec.self)?.curveName ?? "secp256r1"
            let value = vm.sweepCurveConstants(name).order
            return .object(vm.allocateForeign("java.math.BigInteger", value))
        }
        register("java.security.spec.ECParameterSpec.getCofactor()I") { vm, _ in .int(1) }
        register("java.security.spec.ECParameterSpec.getGenerator()Ljava/security/spec/ECPoint;") { vm, args in
            let name = vm.payload(at: vm.handle(args, 0), as: NativeSweepECParameterSpec.self)?.curveName ?? "secp256r1"
            let constants = vm.sweepCurveConstants(name)
            let point = NativeECPoint(x: constants.gx, y: constants.gy)
            return .object(vm.allocateForeign("java.security.spec.ECPoint", point))
        }
        register("java.security.spec.EllipticCurve.getField()Ljava/security/spec/ECField;") { vm, args in
            let name = vm.payload(at: vm.handle(args, 0), as: NativeSweepEllipticCurve.self)?.curveName ?? "secp256r1"
            let p = vm.sweepCurveConstants(name).p
            let field = NativeECPoint(x: p, y: nil)
            return .object(vm.allocateForeign("java.security.spec.ECFieldFp", field))
        }
        register("java.security.spec.EllipticCurve.getA()Ljava/math/BigInteger;") { vm, args in
            let name = vm.payload(at: vm.handle(args, 0), as: NativeSweepEllipticCurve.self)?.curveName ?? "secp256r1"
            return .object(vm.allocateForeign("java.math.BigInteger", vm.sweepCurveConstants(name).a))
        }
        register("java.security.spec.EllipticCurve.getB()Ljava/math/BigInteger;") { vm, args in
            let name = vm.payload(at: vm.handle(args, 0), as: NativeSweepEllipticCurve.self)?.curveName ?? "secp256r1"
            return .object(vm.allocateForeign("java.math.BigInteger", vm.sweepCurveConstants(name).b))
        }
        register("java.security.spec.EllipticCurve.getSeed()[B") { _, _ in .object(0) }
        register("java.security.spec.ECFieldFp.getP()Ljava/math/BigInteger;") { vm, args in
            let p = vm.payload(at: vm.handle(args, 0), as: NativeECPoint.self)?.x ?? NativeBigInteger()
            return .object(vm.allocateForeign("java.math.BigInteger", p))
        }
        register("java.security.spec.ECFieldFp.getFieldSize()I") { vm, args in
            let p = vm.payload(at: vm.handle(args, 0), as: NativeECPoint.self)?.x ?? NativeBigInteger()
            return .int(Int32(p.bitLength))
        }
        register("java.security.spec.ECField.getFieldSize()I") { vm, args in
            let p = vm.payload(at: vm.handle(args, 0), as: NativeECPoint.self)?.x ?? NativeBigInteger()
            return .int(Int32(p.bitLength))
        }
        register("javax.net.ssl.SSLContext.init([Ljavax/net/ssl/KeyManager;[Ljavax/net/ssl/TrustManager;Ljava/security/SecureRandom;)V") { _, _ in .void }
        register("javax.net.ssl.SSLContext.getSocketFactory()Ljavax/net/ssl/SSLSocketFactory;") { vm, _ in
            .object(vm.allocateForeign("javax.net.ssl.SSLSocketFactory", NSNull()))
        }
        register("javax.net.ssl.SSLContext.getServerSocketFactory()Ljavax/net/ssl/SSLServerSocketFactory;") { vm, _ in
            .object(vm.allocateForeign("javax.net.ssl.SSLServerSocketFactory", NSNull()))
        }
        register("javax.net.ssl.SSLContext.getProtocol()Ljava/lang/String;") { vm, _ in
            .object(vm.stringHandle("TLS"))
        }
        for descriptor in ["()Ljavax/net/ssl/SSLEngine;", "(Ljava/lang/String;I)Ljavax/net/ssl/SSLEngine;"] {
            register("javax.net.ssl.SSLContext.createSSLEngine\(descriptor)") { vm, _ in
                .object(vm.allocateForeign("javax.net.ssl.SSLEngine", NSNull()))
            }
        }
        for name in ["getDefaultSSLParameters", "getSupportedSSLParameters"] {
            register("javax.net.ssl.SSLContext.\(name)()Ljavax/net/ssl/SSLParameters;") { vm, _ in
                .object(vm.allocateForeign("javax.net.ssl.SSLParameters", NSNull()))
            }
        }
        register("javax.net.ssl.SSLContext.getServerSessionContext()Ljavax/net/ssl/SSLSessionContext;") { vm, _ in
            .object(vm.allocateForeign("javax.net.ssl.SSLSessionContext", NSNull()))
        }
        register("javax.net.ssl.SSLContext.getClientSessionContext()Ljavax/net/ssl/SSLSessionContext;") { vm, _ in
            .object(vm.allocateForeign("javax.net.ssl.SSLSessionContext", NSNull()))
        }
        register("javax.net.ssl.TrustManagerFactory.init(Ljava/security/KeyStore;)V") { _, _ in .void }
        register("javax.net.ssl.TrustManagerFactory.getInstance(Ljava/lang/String;)Ljavax/net/ssl/TrustManagerFactory;") { vm, args in
            .object(vm.allocateForeign("javax.net.ssl.TrustManagerFactory", vm.text(args, 0)))
        }
        register("javax.net.ssl.TrustManagerFactory.getTrustManagers()[Ljavax/net/ssl/TrustManager;") { vm, _ in
            let manager = vm.allocateForeign("javax.net.ssl.X509TrustManager", NSNull())
            let array = HeapArray(typeDescriptor: "[Ljavax/net/ssl/TrustManager;", words: [manager])
            return .object(vm.allocate(.array(array)))
        }
        register("javax.net.ssl.X509TrustManager.checkServerTrusted([Ljava/security/cert/X509Certificate;Ljava/lang/String;)V") { _, _ in .void }
        register("javax.net.ssl.X509TrustManager.getAcceptedIssuers()[Ljava/security/cert/X509Certificate;") { vm, _ in
            .object(vm.allocate(.array(HeapArray(typeDescriptor: "[Ljava/security/cert/X509Certificate;", words: []))))
        }
        register("java.security.KeyStore.getInstance(Ljava/lang/String;Ljava/lang/String;)Ljava/security/KeyStore;") { vm, _ in
            .object(vm.allocateForeign("java.security.KeyStore", NSNull()))
        }
        register("java.security.KeyStore.getInstance(Ljava/lang/String;)Ljava/security/KeyStore;") { vm, _ in
            .object(vm.allocateForeign("java.security.KeyStore", NSNull()))
        }
        register("java.security.KeyStore.getDefaultType()Ljava/lang/String;") { vm, _ in
            .object(vm.stringHandle("PKCS12"))
        }
        register("java.security.KeyStore.load(Ljava/security/KeyStore$LoadStoreParameter;)V") { _, _ in .void }
        register("java.security.KeyStore.load(Ljava/io/InputStream;[C)V") { _, _ in .void }
        register("java.security.KeyStore.load(Ljava/io/InputStream;[C[C)V") { _, _ in .void }
        register("java.security.KeyStore.load(Ljava/io/InputStream;)V") { _, _ in .void }
        register("java.security.KeyStore.store(Ljava/io/OutputStream;[C)V") { _, _ in .void }
        register("java.security.KeyStore.setCertificateEntry(Ljava/lang/String;Ljava/security/cert/Certificate;)V") { _, _ in .void }
        register("java.security.KeyStore.setKeyEntry(Ljava/lang/String;Ljava/security/Key;[C[Ljava/security/cert/Certificate;)V") { _, _ in .void }
        register("java.security.KeyStore.setKeyEntry(Ljava/lang/String;Ljava/security/Key;[C)Ljava/security/cert/Certificate;[Ljava/security/cert/Certificate;)V") { _, _ in .void }
        register("java.security.KeyStore.getCertificate(Ljava/lang/String;)Ljava/security/cert/Certificate;") { vm, _ in
            .object(vm.allocateForeign("java.security.cert.Certificate", NSNull()))
        }
        register("java.security.KeyStore.getCertificateChain(Ljava/lang/String;)[Ljava/security/cert/Certificate;") { vm, _ in
            .object(vm.allocate(.array(HeapArray(typeDescriptor: "[Ljava/security/cert/Certificate;", words: []))))
        }
        register("java.security.KeyStore.containsAlias(Ljava/lang/String;)Z") { _, _ in .int(0) }
        register("java.security.KeyStore.deleteEntry(Ljava/lang/String;)V") { _, _ in .void }
        register("java.security.KeyStore.isKeyEntry(Ljava/lang/String;)Z") { _, _ in .int(0) }
        register("java.security.KeyStore.isCertificateEntry(Ljava/lang/String;)Z") { _, _ in .int(0) }
        register("java.security.KeyStore.getCreationDate(Ljava/lang/String;)Ljava/util/Date;") { vm, _ in
            .object(0)
        }
        register("java.security.KeyStore.getCertificateAlias(Ljava/security/cert/Certificate;)Ljava/lang/String;") { vm, _ in
            .object(vm.stringHandle("ca"))
        }
        register("java.security.KeyStore.getKey(Ljava/lang/String;[C)Ljava/security/Key;") { vm, _ in
            .object(vm.allocateForeign("java.security.Key", NSNull()))
        }
        register("java.security.KeyStore.size()I") { _, _ in .int(0) }
        register("java.security.KeyStore.aliases()Ljava/util/Enumeration;") { vm, _ in
            .object(vm.allocateForeign("java.util.Enumeration", NativeIterator([])))
        }

        register("okhttp3.RequestBody.writeTo(Lokio/BufferedSink;)V") { vm, args in
            let body = vm.handle(args, 0)
            let data: Data
            if let request = vm.payload(at: body, as: NativeRequestBody.self) {
                data = request.data
            } else if let source = vm.payload(at: body, as: NativeSource.self) {
                data = source.remaining
            } else if let text = vm.string(at: body) {
                data = Data(text.utf8)
            } else {
                data = Data()
            }
            let sink = vm.handle(args, 1)
            if sink != 0 {
                if let target = vm.payload(at: sink, as: NativeSource.self) {
                    target.data.append(data)
                    target.persist()
                } else if let target = vm.payload(at: sink, as: NativeRequestBody.self) {
                    _ = target
                    _ = data
                }
            }
            return .void
        }
        register("okhttp3.Request.tag(Lkotlin/reflect/KClass;)Ljava/lang/Object;") { vm, args in
            let request = try vm.request(args, 0, "Request.tag")
            let className = vm.payload(at: vm.handle(args, 1), as: NativeKClass.self)?.name
                ?? vm.className(ofClassHandle: vm.handle(args, 1))
            let descriptor = "L" + className.replacingOccurrences(of: ".", with: "/") + ";"
            if let tag = request.tags[descriptor] { return .object(tag) }
            if let tag = request.tags[className] { return .object(tag) }
            return .object(0)
        }
        register("okhttp3.Request$Builder.tag(Lkotlin/reflect/KClass;Ljava/lang/Object;)Lokhttp3/Request$Builder;") { vm, args in
            let request = try vm.request(args, 0, "Request.Builder.tag")
            let className = vm.payload(at: vm.handle(args, 1), as: NativeKClass.self)?.name
                ?? vm.className(ofClassHandle: vm.handle(args, 1))
            request.tags["L" + className.replacingOccurrences(of: ".", with: "/") + ";"] = vm.handle(args, 2)
            request.tags[className] = vm.handle(args, 2)
            return .object(vm.handle(args, 0))
        }

        register("java.security.Key.getEncoded()[B") { vm, args in
            let handle = vm.handle(args, 0)
            let data: Data
            if let material = vm.payload(at: handle, as: NativeSweepKeyMaterial.self) {
                data = material.data
            } else if let key = vm.payload(at: handle, as: NativeSecretKeySpec.self) {
                data = key.data
            } else {
                data = vm.payload(at: handle, as: Data.self) ?? Data()
            }
            return .object(vm.byteArray(data))
        }
        register("java.security.interfaces.ECPublicKey.getW()Ljava/security/spec/ECPoint;") { vm, args in
            let handle = vm.handle(args, 0)
            let point = vm.payload(at: handle, as: NativeSweepKeyMaterial.self)?.point
                ?? NativeECPoint(x: NativeBigInteger(), y: NativeBigInteger())
            return .object(vm.allocateForeign("java.security.spec.ECPoint", point))
        }
        register("java.security.spec.ECPoint.getAffineX()Ljava/math/BigInteger;") { vm, args in
            let point = vm.payload(at: vm.handle(args, 0), as: NativeECPoint.self)
            return .object(vm.allocateForeign("java.math.BigInteger", point?.x ?? NativeBigInteger()))
        }
        register("java.security.spec.ECPoint.getAffineY()Ljava/math/BigInteger;") { vm, args in
            let point = vm.payload(at: vm.handle(args, 0), as: NativeECPoint.self)
            return .object(vm.allocateForeign("java.math.BigInteger", point?.y ?? NativeBigInteger()))
        }
        register("java.security.spec.ECPublicKeySpec.<init>(Ljava/security/spec/ECPoint;Ljava/security/spec/ECParameterSpec;)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("ECPublicKeySpec.<init>") }
            vm.foreign[vm.handle(args, 0)] = vm.payload(at: vm.handle(args, 1), as: NativeECPoint.self)
            return .void
        }
        register("java.security.KeyFactory.generatePublic(Ljava/security/spec/KeySpec;)Ljava/security/PublicKey;") { vm, args in
            let spec = vm.handle(args, 1)
            var data = Data()
            var point: NativeECPoint?
            if let encoded = vm.payload(at: spec, as: Data.self) {
                data = encoded
                point = vm.sweepPoint(fromSPKI: encoded)
            } else if let specPoint = vm.payload(at: spec, as: NativeECPoint.self) {
                point = specPoint
            }
            let material = NativeSweepKeyMaterial(data: data, point: point)
            return .object(vm.allocateForeign("java.security.interfaces.ECPublicKey", material))
        }
        register("java.security.interfaces.ECPrivateKey.getS()Ljava/math/BigInteger;") { vm, args in
            let data = vm.payload(at: vm.handle(args, 0), as: NativeSweepKeyMaterial.self)?.data ?? Data()
            return .object(vm.allocateForeign("java.math.BigInteger", NativeBigInteger(bytes: [0] + [UInt8](data)) ?? NativeBigInteger()))
        }
        register("javax.crypto.KeyAgreement.init(Ljava/security/Key;)V") { vm, args in
            let agreement = NativeSweepKeyAgreement()
            if let material = vm.payload(at: vm.handle(args, 1), as: NativeSweepKeyMaterial.self),
               !material.data.isEmpty {
                agreement.privateKey = try? P256.KeyAgreement.PrivateKey(rawRepresentation: material.data)
                if agreement.privateKey == nil {
                    agreement.privateKey = try? P256.KeyAgreement.PrivateKey(derRepresentation: material.data)
                }
            }
            vm.foreign[vm.handle(args, 0)] = agreement
            return .void
        }
        register("javax.crypto.KeyAgreement.doPhase(Ljava/security/Key;Z)Ljava/security/Key;") { vm, args in
            guard let agreement = vm.payload(at: vm.handle(args, 0), as: NativeSweepKeyAgreement.self),
                  let privateKey = agreement.privateKey,
                  let material = vm.payload(at: vm.handle(args, 1), as: NativeSweepKeyMaterial.self)
            else { return .object(vm.handle(args, 1)) }
            var publicKey: P256.KeyAgreement.PublicKey?
            if let point = material.point {
                let x = vm.sweepBigEndian(point.x, count: 32)
                let y = vm.sweepBigEndian(point.y, count: 32)
                if x.count == 32, y.count == 32 {
                    publicKey = try? P256.KeyAgreement.PublicKey(x963Representation: Data([0x04] + x + y))
                }
            }
            if publicKey == nil, !material.data.isEmpty {
                publicKey = try? P256.KeyAgreement.PublicKey(x963Representation: material.data)
                if publicKey == nil {
                    publicKey = try? P256.KeyAgreement.PublicKey(derRepresentation: material.data)
                }
            }
            if let publicKey, let shared = try? privateKey.sharedSecretFromKeyAgreement(with: publicKey) {
                agreement.secret = shared.withUnsafeBytes { Data($0) }
            }
            return .object(vm.handle(args, 1))
        }
        register("javax.crypto.KeyAgreement.generateSecret()[B") { vm, args in
            let secret = vm.payload(at: vm.handle(args, 0), as: NativeSweepKeyAgreement.self)?.secret ?? Data()
            return .object(vm.byteArray(secret))
        }
        register("javax.crypto.SecretKeyFactory.generateSecret(Ljava/security/spec/KeySpec;)Ljavax/crypto/SecretKey;") { vm, args in
            let algorithm = vm.payload(at: vm.handle(args, 0), as: String.self) ?? "RAW"
            let spec = vm.handle(args, 1)
            var data: Data
            if let pbe = vm.payload(at: spec, as: NativeSweepPBEKeySpec.self) {
                let upper = algorithm.uppercased()
                if upper.contains("PBKDF2"), !pbe.salt.isEmpty, pbe.iterations > 0 {
                    let length = min(max(pbe.keyLength > 0 ? pbe.keyLength / 8 : 32, 1), 4096)
                    var derived = Data(count: length)
                    let prf: CCPseudoRandomAlgorithm
                    if upper.contains("SHA512") { prf = CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA512) }
                    else if upper.contains("SHA256") { prf = CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256) }
                    else { prf = CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA1) }
                    let status = derived.withUnsafeMutableBytes { output in
                        pbe.salt.withUnsafeBytes { salt in
                            pbe.password.withUnsafeBytes { password in
                                CCKeyDerivationPBKDF(
                                    CCPBKDFAlgorithm(kCCPBKDF2),
                                    password.bindMemory(to: Int8.self).baseAddress,
                                    pbe.password.count,
                                    salt.bindMemory(to: UInt8.self).baseAddress,
                                    pbe.salt.count,
                                    prf,
                                    UInt32(pbe.iterations),
                                    output.bindMemory(to: UInt8.self).baseAddress,
                                    length
                                )
                            }
                        }
                    }
                    data = status == kCCSuccess ? derived : pbe.password
                } else {
                    data = pbe.password
                }
            } else if let secret = vm.payload(at: spec, as: NativeSecretKeySpec.self) {
                data = secret.data
            } else if let raw = vm.payload(at: spec, as: Data.self) {
                data = raw
            } else {
                data = Data()
            }
            return .object(vm.allocateForeign("javax.crypto.SecretKey", NativeSecretKeySpec(data, algorithm: algorithm)))
        }
        for descriptor in ["([C)V", "([C[BII)V"] {
            register("javax.crypto.spec.PBEKeySpec.<init>\(descriptor)") { vm, args in
                guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("PBEKeySpec.<init>") }
                let password = vm.sweepCharPassword(vm.handle(args, 1))
                let salt = descriptor == "([C[BII)V" ? vm.byteArrayData(vm.handle(args, 2)) : Data()
                let iterations = descriptor == "([C[BII)V" ? Int(vm.int(args, 3)) : 0
                let keyLength = descriptor == "([C[BII)V" ? Int(vm.int(args, 4)) : 0
                vm.foreign[vm.handle(args, 0)] = NativeSweepPBEKeySpec(password: password, salt: salt, iterations: iterations, keyLength: keyLength)
                return .void
            }
        }
        register("javax.crypto.spec.PBEKeySpec.<init>([C[BII)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("PBEKeySpec.<init>") }
            let password = vm.sweepCharPassword(vm.handle(args, 1))
            let salt = vm.byteArrayData(vm.handle(args, 2))
            let iterations = Int(vm.int(args, 3))
            let keyLength = Int(vm.int(args, 4))
            vm.foreign[vm.handle(args, 0)] = NativeSweepPBEKeySpec(password: password, salt: salt, iterations: iterations, keyLength: keyLength)
            return .void
        }
        register("java.security.KeyPairGenerator.generateKeyPair()Ljava/security/KeyPair;") { vm, _ in
            let key = P256.Signing.PrivateKey()
            var point: NativeECPoint?
            let x963 = [UInt8](key.publicKey.x963Representation)
            if x963.count >= 65, x963[0] == 0x04 {
                let xBytes = Array(x963[1..<33])
                let yBytes = Array(x963[33..<65])
                point = NativeECPoint(
                    x: NativeBigInteger(bytes: [0] + xBytes),
                    y: NativeBigInteger(bytes: [0] + yBytes)
                )
            }
            let publicKey = vm.allocateForeign(
                "java.security.interfaces.ECPublicKey",
                NativeSweepKeyMaterial(data: key.publicKey.derRepresentation, point: point)
            )
            let privateKey = vm.allocateForeign(
                "java.security.interfaces.ECPrivateKey",
                NativeSweepKeyMaterial(data: key.rawRepresentation)
            )
            return .object(vm.allocateForeign("java.security.KeyPair", NativeKeyPair(privateKey: privateKey, publicKey: publicKey)))
        }
    }

    func sweepBigEndian(_ value: NativeBigInteger?, count: Int) -> [UInt8] {
        guard let value else { return [UInt8](repeating: 0, count: count) }
        var bytes: [UInt8] = []
        for word in value.words.reversed() {
            bytes.append(UInt8((word >> 24) & 0xFF))
            bytes.append(UInt8((word >> 16) & 0xFF))
            bytes.append(UInt8((word >> 8) & 0xFF))
            bytes.append(UInt8(word & 0xFF))
        }
        if bytes.count > count {
            bytes.removeFirst(bytes.count - count)
        } else if bytes.count < count {
            bytes = [UInt8](repeating: 0, count: count - bytes.count) + bytes
        }
        return bytes
    }

    private func sweepPoint(fromSPKI data: Data) -> NativeECPoint? {
        let bytes = [UInt8](data)
        guard bytes.count >= 65 else { return nil }
        // The uncompressed point is the trailing 0x04 || X || Y sequence.
        for start in stride(from: bytes.count - 65, through: 0, by: -1) where bytes[start] == 0x04 {
            let x = Array(bytes[(start + 1)..<(start + 33)])
            let y = Array(bytes[(start + 33)..<(start + 65)])
            if x.count == 32, y.count == 32 {
                return NativeECPoint(
                    x: NativeBigInteger(bytes: [0] + x),
                    y: NativeBigInteger(bytes: [0] + y)
                )
            }
        }
        return nil
    }

    // MARK: - jsoup

    private func installSweepJsoupStandIns() {
        register("org.jsoup.nodes.Document.selectFirst(Lorg/jsoup/select/Evaluator;)Lorg/jsoup/nodes/Element;") { vm, args in
            let node = try vm.node(args, 0, "Document.selectFirst")
            guard let evaluator = vm.payload(at: vm.handle(args, 1), as: NativeEvaluator.self) else { return .object(0) }
            guard let match = CssSelector.first(node, evaluator.tag) else { return .object(0) }
            return .object(vm.allocateForeign("org.jsoup.nodes.Element", match))
        }
        register("org.jsoup.nodes.Document.head()Lorg/jsoup/nodes/Element;") { vm, args in
            let node = try vm.node(args, 0, "Document.head")
            if let found = CssSelector.first(node, "head") {
                return .object(vm.allocateForeign("org.jsoup.nodes.Element", found))
            }
            let head = HtmlNode(tag: "head")
            head.parent = node
            return .object(vm.allocateForeign("org.jsoup.nodes.Element", head))
        }
        register("org.jsoup.nodes.Element.parents()Lorg/jsoup/select/Elements;") { vm, args in
            let node = try vm.node(args, 0, "Element.parents")
            var ancestors: [UInt32] = []
            var current = node.parent
            while let candidate = current {
                if candidate.tag != "#document" {
                    ancestors.append(vm.allocateForeign("org.jsoup.nodes.Element", candidate))
                }
                current = candidate.parent
            }
            return .object(vm.listHandle(ancestors, className: "org.jsoup.select.Elements"))
        }
        register("org.jsoup.nodes.Element.ownerDocument()Lorg/jsoup/nodes/Document;") { vm, args in
            let node = try vm.node(args, 0, "Element.ownerDocument")
            var root = node
            while let parent = root.parent { root = parent }
            return .object(vm.documentHandle(root, baseUri: root.baseUri ?? node.documentBase))
        }
        register("org.jsoup.nodes.Element.hasText()Z") { vm, args in
            let node = try vm.node(args, 0, "Element.hasText")
            return .int(node.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0 : 1)
        }
        register("org.jsoup.nodes.Element.attributes()Lorg/jsoup/nodes/Attributes;") { vm, args in
            let node = try vm.node(args, 0, "Element.attributes")
            return .object(vm.allocateForeign("org.jsoup.nodes.Attributes", NativeSweepJsoupAttributes(node.attributes)))
        }
        let attributes = "org.jsoup.nodes.Attributes"
        register("\(attributes).get(Ljava/lang/String;)Ljava/lang/String;") { vm, args in
            guard let holder = vm.payload(at: vm.handle(args, 0), as: NativeSweepJsoupAttributes.self) else { return .object(vm.stringHandle("")) }
            let name = vm.text(args, 1)
            let value = holder.entries.first { $0.0.caseInsensitiveCompare(name) == .orderedSame }?.1 ?? ""
            return .object(vm.stringHandle(value))
        }
        register("\(attributes).hasKey(Ljava/lang/String;)Z") { vm, args in
            guard let holder = vm.payload(at: vm.handle(args, 0), as: NativeSweepJsoupAttributes.self) else { return .int(0) }
            let name = vm.text(args, 1)
            return .int(holder.entries.contains { $0.0.caseInsensitiveCompare(name) == .orderedSame } ? 1 : 0)
        }
        register("\(attributes).size()I") { vm, args in
            .int(Int32(vm.payload(at: vm.handle(args, 0), as: NativeSweepJsoupAttributes.self)?.entries.count ?? 0))
        }
        register("\(attributes).iterator()Ljava/util/Iterator;") { vm, args in
            let entries = vm.payload(at: vm.handle(args, 0), as: NativeSweepJsoupAttributes.self)?.entries ?? []
            let pairs = entries.map { name, value in
                vm.allocateForeign("org.jsoup.nodes.Attribute", NativePair(vm.stringHandle(name), vm.stringHandle(value)))
            }
            return .object(vm.allocateForeign("java.util.Iterator", NativeIterator(pairs)))
        }
        register("org.jsoup.nodes.Attribute.getKey()Ljava/lang/String;") { vm, args in
            guard let pair = vm.payload(at: vm.handle(args, 0), as: NativePair.self) else { return .object(vm.stringHandle("")) }
            return .object(pair.first)
        }
        register("org.jsoup.nodes.Attribute.getValue()Ljava/lang/String;") { vm, args in
            guard let pair = vm.payload(at: vm.handle(args, 0), as: NativePair.self) else { return .object(vm.stringHandle("")) }
            return .object(pair.second)
        }
        let elements = "org.jsoup.select.Elements"
        register("\(elements).hasAttr(Ljava/lang/String;)Z") { vm, args in
            let items = vm.elements(of: vm.handle(args, 0)) ?? []
            let name = vm.text(args, 1)
            let found = items.contains { item in
                vm.payload(at: item, as: HtmlNode.self)?.attribute(name) != nil
            }
            return .int(found ? 1 : 0)
        }
        register("\(elements).hasClass(Ljava/lang/String;)Z") { vm, args in
            let items = vm.elements(of: vm.handle(args, 0)) ?? []
            let wanted = vm.text(args, 1)
            let found = items.contains { item in
                guard let node = vm.payload(at: item, as: HtmlNode.self) else { return false }
                return (node.attribute("class") ?? "").split(whereSeparator: { $0.isWhitespace }).contains(Substring(wanted))
            }
            return .int(found ? 1 : 0)
        }
        register("\(elements).not(Ljava/lang/String;)Lorg/jsoup/select/Elements;") { vm, args in
            let items = vm.elements(of: vm.handle(args, 0)) ?? []
            let selector = vm.text(args, 1)
            let kept = items.filter { item in
                guard let node = vm.payload(at: item, as: HtmlNode.self) else { return true }
                return !CssSelector.matches(node, selector)
            }
            return .object(vm.listHandle(kept, className: elements))
        }
        register("\(elements).eachAttr(Ljava/lang/String;)Ljava/util/List;") { vm, args in
            let items = vm.elements(of: vm.handle(args, 0)) ?? []
            let name = vm.text(args, 1)
            let values = items.compactMap { item -> UInt32? in
                guard let node = vm.payload(at: item, as: HtmlNode.self),
                      let value = node.attribute(name) else { return nil }
                return vm.stringHandle(value)
            }
            return .object(vm.listHandle(values))
        }
        register("\(elements).selectFirst(Ljava/lang/String;)Lorg/jsoup/nodes/Element;") { vm, args in
            let items = vm.elements(of: vm.handle(args, 0)) ?? []
            let selector = vm.text(args, 1)
            for item in items {
                guard let node = vm.payload(at: item, as: HtmlNode.self) else { continue }
                if let match = CssSelector.first(node, selector) {
                    return .object(vm.allocateForeign("org.jsoup.nodes.Element", match))
                }
            }
            return .object(0)
        }
        register("\(attributes).asList()Ljava/util/List;") { vm, args in
            let entries = vm.payload(at: vm.handle(args, 0), as: NativeSweepJsoupAttributes.self)?.entries ?? []
            let attributes = entries.map { name, value in
                vm.allocateForeign("org.jsoup.nodes.Attribute", NativePair(vm.stringHandle(name), vm.stringHandle(value)))
            }
            return .object(vm.listHandle(attributes))
        }
    }

    // MARK: - Serialization

    private func installSweepSerializationStandIns() {
        let decoder = "kotlinx.serialization.encoding.AbstractDecoder"
        register("\(decoder).decodeSerializableValue(Lkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;") { vm, args in
            if let payload = try? vm.jsonDecoder(args, 0, "decodeSerializableValue") {
                return try vm.decodeSerializable(vm.handle(args, 1), element: payload.element)
            }
            let decoderHandle = vm.handle(args, 0)
            let strategy = vm.handle(args, 1)
            let twoArgument = "(Lkotlinx/serialization/DeserializationStrategy;Ljava/lang/Object;)Ljava/lang/Object;"
            if decoderHandle != 0,
               vm.definesOwnMethod("decodeSerializableValue", descriptor: twoArgument, on: decoderHandle) {
                return try vm.call(
                    method: "decodeSerializableValue",
                    descriptor: twoArgument,
                    on: decoderHandle,
                    arguments: [.object(strategy), .object(0)]
                ).value
            }
            if decoderHandle != 0, strategy != 0 {
                return try vm.call(
                    method: "deserialize",
                    descriptor: "(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;",
                    on: strategy,
                    arguments: [.object(decoderHandle)]
                ).value
            }
            if let source = vm.sweepFindSource(in: decoderHandle) {
                let text = String(decoding: source.remaining.isEmpty ? source.data : source.remaining, as: UTF8.self)
                source.offset = source.data.count
                let element = try vm.jsonHandle(fromText: text)
                return try vm.decodeSerializable(strategy, element: element)
            }
            return try vm.decodeSerializable(strategy, element: vm.jsonNullHandle())
        }

        let composite = "kotlinx.serialization.encoding.CompositeDecoder"
        register("\(composite).decodeSequentially()Z") { _, _ in .int(0) }
        register("\(composite).decodeCollectionSize(Lkotlinx/serialization/descriptors/SerialDescriptor;)I") { _, _ in .int(-1) }
            register("\(composite).decodeSerializableElement(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;") { vm, args in
            let decoderHandle = vm.handle(args, 0)
            let strategy = vm.handle(args, 3)
            return try vm.call(
                method: "decodeSerializableValue",
                descriptor: "(Lkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;",
                on: decoderHandle,
                arguments: [.object(strategy)]
            ).value
        }
        register("\(composite).decodeSerializableElement(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
            let decoderHandle = vm.handle(args, 0)
            let strategy = vm.handle(args, 3)
            return try vm.call(
                method: "decodeSerializableValue",
                descriptor: "(Lkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;",
                on: decoderHandle,
                arguments: [.object(strategy)]
            ).value
        }
        register("\(composite).decodeNullableSerializableElement(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;") { vm, args in
            let decoderHandle = vm.handle(args, 0)
            let mark = try vm.call(method: "decodeNotNullMark", descriptor: "()Z", on: decoderHandle).value
            guard case .int(let present) = mark, present != 0 else { return .object(0) }
            return try vm.call(
                method: "decodeSerializableElement",
                descriptor: "(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;",
                on: decoderHandle,
                arguments: [.object(vm.handle(args, 1)), .int(vm.int(args, 2)), .object(vm.handle(args, 3))]
            ).value
        }
        register("\(composite).decodeNullableSerializableElement(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
            let decoderHandle = vm.handle(args, 0)
            let mark = try vm.call(method: "decodeNotNullMark", descriptor: "()Z", on: decoderHandle).value
            guard case .int(let present) = mark, present != 0 else { return .object(0) }
            return try vm.call(
                method: "decodeSerializableElement",
                descriptor: "(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;",
                on: decoderHandle,
                arguments: [.object(vm.handle(args, 1)), .int(vm.int(args, 2)), .object(vm.handle(args, 3))]
            ).value
        }
        for (suffix, primitive, primitiveDescriptor) in [
            ("BooleanElement", "decodeBoolean", "()Z"),
            ("ByteElement", "decodeByte", "()B"),
            ("CharElement", "decodeChar", "()C"),
            ("DoubleElement", "decodeDouble", "()D"),
            ("FloatElement", "decodeFloat", "()F"),
            ("IntElement", "decodeInt", "()I"),
            ("LongElement", "decodeLong", "()J"),
            ("ShortElement", "decodeShort", "()S"),
            ("StringElement", "decodeString", "()Ljava/lang/String;"),
        ] {
            register("\(composite).\(suffix == "StringElement" ? "decodeStringElement" : "decode\(suffix)")(Lkotlinx/serialization/descriptors/SerialDescriptor;I)\(String(primitiveDescriptor.dropFirst(2)))") { vm, args in
                try vm.call(method: primitive, descriptor: primitiveDescriptor, on: vm.handle(args, 0)).value
            }
        }

        let collection = "kotlinx.serialization.internal.AbstractCollectionSerializer"
        register("\(collection).merge(Lkotlinx/serialization/encoding/Decoder;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
            let serializer = vm.handle(args, 0)
            let decoderHandle = vm.handle(args, 1)
            let previous = vm.handle(args, 2)
            let className = vm.sweepClassName(of: serializer)
            let isSet = className.contains("SetSerializer")
            let descriptor: UInt32
            if let outcome = try? vm.call(
                method: "getDescriptor",
                descriptor: "()Lkotlinx/serialization/descriptors/SerialDescriptor;",
                on: serializer
            ), case .object(let value) = outcome.value, value != 0 {
                descriptor = value
            } else {
                let fallback = NativeSerialDescriptor(name: "kotlin.collections.ArrayList")
                fallback.kind = 2
                descriptor = vm.allocateForeign("kotlinx.serialization.descriptors.SerialDescriptor", fallback)
            }
            let begin = try vm.call(
                method: "beginStructure",
                descriptor: "(Lkotlinx/serialization/descriptors/SerialDescriptor;)Lkotlinx/serialization/encoding/CompositeDecoder;",
                on: decoderHandle,
                arguments: [.object(descriptor)]
            )
            guard case .object(let compositeHandle) = begin.value, compositeHandle != 0 else {
                return .object(vm.listHandle([], className: isSet ? "java.util.LinkedHashSet" : "java.util.ArrayList"))
            }
            let elementSerializer = vm.payload(at: serializer, as: NativeSerializerBox.self)?.first ?? 0
            var items: [UInt32] = []
            if let existing = previous != 0 ? vm.payload(at: previous, as: NativeList.self) : nil {
                items = existing.items
            }
            while items.count < 100_000 {
                let indexOutcome = try vm.call(
                    method: "decodeElementIndex",
                    descriptor: "(Lkotlinx/serialization/descriptors/SerialDescriptor;)I",
                    on: compositeHandle,
                    arguments: [.object(descriptor)]
                )
                guard case .int(let rawIndex) = indexOutcome.value, rawIndex >= 0 else { break }
                let elementOutcome = try vm.call(
                    method: "decodeSerializableElement",
                    descriptor: "(Lkotlinx/serialization/descriptors/SerialDescriptor;ILkotlinx/serialization/DeserializationStrategy;)Ljava/lang/Object;",
                    on: compositeHandle,
                    arguments: [.object(descriptor), .int(rawIndex), .object(elementSerializer)]
                )
                items.append(vm.runtimeHandle(elementOutcome.value))
            }
            _ = try? vm.call(
                method: "endStructure",
                descriptor: "(Lkotlinx/serialization/descriptors/SerialDescriptor;)V",
                on: compositeHandle,
                arguments: [.object(descriptor)]
            )
            return .object(vm.listHandle(items, className: isSet ? "java.util.LinkedHashSet" : "java.util.ArrayList"))
        }

        let enumSerializer = "kotlinx.serialization.internal.EnumSerializer"
        register("\(enumSerializer).serialize(Lkotlinx/serialization/encoding/Encoder;Ljava/lang/Object;)V") { vm, args in
            let encoder = try vm.jsonEncoder(args, 1, "EnumSerializer.serialize")
            let value = vm.handle(args, 2)
            let name = vm.payload(at: value, as: NativeEnum.self)?.name ?? vm.stringValue(of: value)
            encoder.value = vm.jsonStringHandle(name)
            return .void
        }
        register("\(enumSerializer).deserialize(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;") { vm, args in
            let payload = try vm.jsonDecoder(args, 1, "EnumSerializer.deserialize")
            let wanted = vm.elementText(payload.element)
            if let box = vm.payload(at: vm.handle(args, 0), as: NativeSerializerBox.self),
               case .array(let array)? = vm.object(at: box.first) {
                for candidate in array.words {
                    if let value = vm.payload(at: candidate, as: NativeEnum.self), value.name == wanted {
                        return .object(candidate)
                    }
                }
                if !array.words.isEmpty {
                    let index = Int(vm.elementInt(payload.element))
                    if array.words.indices.contains(index) { return .object(array.words[index]) }
                    return .object(array.words[0])
                }
            }
            return .object(0)
        }

        register("kotlinx.serialization.KSerializer.getDescriptor()Lkotlinx/serialization/descriptors/SerialDescriptor;") { vm, args in
            if let object = vm.object(at: vm.handle(args, 0)) {
                let className = vm.runtimeClassName(of: object)
                for name in ["descriptor", "$descriptor"] {
                    if let handle = vm.staticFieldHandle(owner: className, name: name) {
                        return .object(handle)
                    }
                }
                let descriptor = NativeSerialDescriptor(name: className)
                return .object(vm.allocateForeign("kotlinx.serialization.descriptors.SerialDescriptor", descriptor))
            }
            return .object(0)
        }
        register("kotlinx.serialization.internal.ByteArraySerializer.deserialize(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;") { vm, args in
            let decoder = vm.handle(args, 1)
            if let payload = vm.payload(at: decoder, as: NativeJsonDecoder.self),
               let element = vm.jsonElement(at: payload.element) {
                switch element.kind {
                case .array:
                    var bytes: [UInt32] = []
                    for item in element.elements { bytes.append(UInt32(truncatingIfNeeded: vm.elementInt(item))) }
                    return .object(vm.byteArray(Data(bytes.map { UInt8(truncatingIfNeeded: $0) })))
                case .string:
                    let text = vm.elementText(payload.element)
                    if let decoded = Data(base64Encoded: text) { return .object(vm.byteArray(decoded)) }
                    return .object(vm.byteArray(Data(text.utf8)))
                default:
                    return .object(vm.byteArray(Data()))
                }
            }
            if decoder != 0,
               vm.responds(to: "decodeByteArray", descriptor: "()[B", on: decoder),
               case .object(let bytes) = try vm.call(method: "decodeByteArray", descriptor: "()[B", on: decoder).value {
                return .object(bytes)
            }
            return .object(vm.byteArray(Data()))
        }
        for (owner, name, kind) in [
            ("kotlinx.serialization.internal.UnitSerializer", "kotlin.Unit", 1),
            ("kotlinx.serialization.internal.ByteArraySerializer", "kotlin.ByteArray", 2),
            ("kotlinx.serialization.internal.HashMapSerializer", "kotlin.collections.HashMap", 4),
            ("kotlinx.serialization.internal.LinkedHashMapSerializer", "kotlin.collections.LinkedHashMap", 4),
            ("kotlinx.serialization.internal.PairSerializer", "kotlin.Pair", 0),
            ("kotlinx.serialization.internal.TripleSerializer", "kotlin.Triple", 0),
            ("kotlinx.serialization.internal.ReferenceArraySerializer", "kotlin.Array", 2),
            ("kotlinx.serialization.internal.SealedClassSerializer", "kotlinx.serialization.SealedClassSerializer", 0),
        ] {
            register("\(owner).getDescriptor()Lkotlinx/serialization/descriptors/SerialDescriptor;") { vm, _ in
                let descriptor = NativeSerialDescriptor(name: name)
                descriptor.kind = kind
                if kind == 0 {
                    descriptor.elements = [("value", true)]
                }
                return .object(vm.allocateForeign("kotlinx.serialization.descriptors.SerialDescriptor", descriptor))
            }
        }

        let pairSerializer = "kotlinx.serialization.internal.PairSerializer"
        register("\(pairSerializer).serialize(Lkotlinx/serialization/encoding/Encoder;Ljava/lang/Object;)V") { vm, args in
            let encoder = try vm.jsonEncoder(args, 1, "PairSerializer.serialize")
            let box = vm.payload(at: vm.handle(args, 0), as: NativeSerializerBox.self)
            let pair = vm.payload(at: vm.handle(args, 2), as: NativePair.self)
            let array = NativeJson(kind: .array)
            let arrayHandle = vm.allocateForeign("kotlinx.serialization.json.JsonArray", array)
            let values: [UInt32] = [pair?.first ?? 0, pair?.second ?? 0]
            let serializers: [UInt32] = [box?.first ?? 0, box?.second ?? 0]
            for index in 0..<2 {
                if values[index] == 0 { array.elements.append(vm.jsonNullHandle()); continue }
                array.elements.append(try vm.encodeSerializable(serializers[index], value: values[index]))
            }
            encoder.value = arrayHandle
            return .void
        }
        register("\(pairSerializer).deserialize(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;") { vm, args in
            let payload = try vm.jsonDecoder(args, 1, "PairSerializer.deserialize")
            let box = vm.payload(at: vm.handle(args, 0), as: NativeSerializerBox.self)
            guard let json = vm.jsonElement(at: payload.element), json.kind == .array else { return .object(0) }
            let first = json.elements.indices.contains(0)
                ? vm.runtimeHandle(try vm.decodeSerializable(box?.first ?? 0, element: json.elements[0]))
                : 0
            let second = json.elements.indices.contains(1)
                ? vm.runtimeHandle(try vm.decodeSerializable(box?.second ?? 0, element: json.elements[1]))
                : 0
            return .object(vm.allocateForeign("kotlin.Pair", NativePair(first, second)))
        }

        let tripleSerializer = "kotlinx.serialization.internal.TripleSerializer"
        register("\(tripleSerializer).<init>(Lkotlinx/serialization/KSerializer;Lkotlinx/serialization/KSerializer;Lkotlinx/serialization/KSerializer;)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("TripleSerializer.<init>") }
            vm.foreign[vm.handle(args, 0)] = NativeSweepTripleSerializer(
                first: vm.handle(args, 1),
                second: vm.handle(args, 2),
                third: vm.handle(args, 3)
            )
            return .void
        }
        register("\(tripleSerializer).serialize(Lkotlinx/serialization/encoding/Encoder;Ljava/lang/Object;)V") { vm, args in
            let encoder = try vm.jsonEncoder(args, 1, "TripleSerializer.serialize")
            let array = NativeJson(kind: .array)
            let arrayHandle = vm.allocateForeign("kotlinx.serialization.json.JsonArray", array)
            let value = vm.handle(args, 2)
            let triple = vm.payload(at: value, as: NativeTriple.self)
            let serializers = vm.payload(at: vm.handle(args, 0), as: NativeSweepTripleSerializer.self)
            let parts: [UInt32] = [triple?.first ?? 0, triple?.second ?? 0, triple?.third ?? 0]
            let partSerializers: [UInt32] = [serializers?.first ?? 0, serializers?.second ?? 0, serializers?.third ?? 0]
            for index in 0..<3 {
                if parts[index] == 0 { array.elements.append(vm.jsonNullHandle()); continue }
                array.elements.append(try vm.encodeSerializable(partSerializers[index], value: parts[index]))
            }
            encoder.value = arrayHandle
            return .void
        }

        let referenceArray = "kotlinx.serialization.internal.ReferenceArraySerializer"
        register("\(referenceArray).<init>(Lkotlin/reflect/KClass;Lkotlinx/serialization/KSerializer;)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("ReferenceArraySerializer.<init>") }
            let className = vm.className(ofClassHandle: vm.handle(args, 1))
            vm.foreign[vm.handle(args, 0)] = NativeSweepReferenceArraySerializer(
                elementSerializer: vm.handle(args, 2),
                elementClass: className
            )
            return .void
        }
        register("\(referenceArray).deserialize(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;") { vm, args in
            let payload = try vm.jsonDecoder(args, 1, "ReferenceArraySerializer.deserialize")
            let box = vm.payload(at: vm.handle(args, 0), as: NativeSweepReferenceArraySerializer.self)
            let element = vm.jsonElement(at: payload.element)
            let items = element?.kind == .array ? element?.elements ?? [] : [payload.element]
            var handles: [UInt32] = []
            for item in items {
                let value = try vm.decodeSerializable(box?.elementSerializer ?? 0, element: item)
                handles.append(vm.runtimeHandle(value))
            }
            let className = box?.elementClass ?? "java.lang.Object"
            let descriptor = className.contains(".") ? "L\(className.replacingOccurrences(of: ".", with: "/"));" : className
            let type = className.contains(".") ? "[L\(className.replacingOccurrences(of: ".", with: "/"));" : "[\(className)"
            _ = descriptor
            return .object(vm.allocate(.array(HeapArray(typeDescriptor: type, words: handles))))
        }

        let objectSerializer = "kotlinx.serialization.internal.ObjectSerializer"
        register("\(objectSerializer).serialize(Lkotlinx/serialization/encoding/Encoder;Ljava/lang/Object;)V") { vm, args in
            let encoder = try vm.jsonEncoder(args, 1, "ObjectSerializer.serialize")
            let result = NativeJson(kind: .object)
            encoder.value = vm.allocateForeign("kotlinx.serialization.json.JsonObject", result)
            return .void
        }

        let sealed = "kotlinx.serialization.SealedClassSerializer"
        register("\(sealed).<init>(Ljava/lang/String;Lkotlin/reflect/KClass;[Lkotlin/reflect/KClass;[Lkotlinx/serialization/KSerializer;[Ljava/lang/annotation/Annotation;)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("SealedClassSerializer.<init>") }
            var serializers: [UInt32] = []
            if case .array(let array)? = vm.object(at: vm.handle(args, 4)) {
                serializers = array.words
            }
            vm.foreign[vm.handle(args, 0)] = NativeSweepSealedSerializer(serializers: serializers)
            return .void
        }
        register("\(sealed).deserialize(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;") { vm, args in
            let payload = try vm.jsonDecoder(args, 1, "SealedClassSerializer.deserialize")
            let box = vm.payload(at: vm.handle(args, 0), as: NativeSweepSealedSerializer.self)
            let serializers = box?.serializers ?? []
            guard !serializers.isEmpty else { return .object(payload.element) }
            let element = vm.jsonElement(at: payload.element)
            let discriminator = element?.member("type") ?? element?.member("class") ?? element?.member("kind")
            let wanted = discriminator.map { vm.elementText($0) } ?? ""
            for serializer in serializers {
                let descriptorOutcome = try? vm.call(method: "getDescriptor", descriptor: "()Lkotlinx/serialization/descriptors/SerialDescriptor;", on: serializer)
                if case .object(let descriptorHandle)? = descriptorOutcome?.value,
                   let descriptor = vm.payload(at: descriptorHandle, as: NativeSerialDescriptor.self),
                   descriptor.name == wanted || descriptor.name.split(separator: ".").last.map(String.init) == wanted {
                    return try vm.decodeSerializable(serializer, element: payload.element)
                }
            }
            return try vm.decodeSerializable(serializers[0], element: payload.element)
        }

        let instantSerializer = "kotlinx.serialization.internal.InstantSerializer"
        register("\(instantSerializer).deserialize(Lkotlinx/serialization/encoding/Decoder;)Ljava/lang/Object;") { vm, args in
            let payload = try vm.jsonDecoder(args, 1, "InstantSerializer.deserialize")
            let text = vm.elementText(payload.element)
            let parsed = vm.sweepInstant(from: text, fallbackMillis: vm.elementLong(payload.element))
            return .object(vm.allocateForeign("kotlin.time.Instant", NativeInstant(seconds: parsed.seconds, nanoseconds: parsed.nanoseconds)))
        }
        register("\(instantSerializer).serialize(Lkotlinx/serialization/encoding/Encoder;Ljava/lang/Object;)V") { vm, args in
            let encoder = try vm.jsonEncoder(args, 1, "InstantSerializer.serialize")
            let handle = vm.handle(args, 2)
            var seconds: Int64 = Int64((Date().timeIntervalSince1970).rounded())
            var nanos: Int32 = 0
            if let instant = vm.payload(at: handle, as: NativeInstant.self) {
                seconds = instant.seconds
                nanos = instant.nanoseconds
            } else if let temporal = vm.payload(at: handle, as: NativeTemporal.self) {
                let parts = Self.sweepSplit(millis: temporal.millis)
                seconds = parts.seconds
                nanos = parts.nanoseconds
            }
            let date = Date(timeIntervalSince1970: Double(seconds))
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            var text = formatter.string(from: date)
            if nanos == 0 {
                formatter.formatOptions = [.withInternetDateTime]
                text = formatter.string(from: date)
            }
            encoder.value = vm.jsonStringHandle(text)
            return .void
        }

        let jsonDecoder = "kotlinx.serialization.json.JsonDecoder"
        register("\(jsonDecoder).decodeJsonElement()Lkotlinx/serialization/json/JsonElement;") { vm, args in
            let payload = try vm.jsonDecoder(args, 0, "decodeJsonElement")
            return .object(payload.element)
        }
        let jsonObject = "kotlinx.serialization.json.JsonObject"
        register("\(jsonObject).keySet()Ljava/util/Set;") { vm, args in
            let json = vm.jsonElement(at: vm.handle(args, 0))
            let keys = (json?.members ?? []).map { vm.stringHandle($0.key) }
            return .object(vm.listHandle(keys, className: "java.util.LinkedHashSet"))
        }
        register("\(jsonObject).get(Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
            guard let json = vm.jsonElement(at: vm.handle(args, 0)), json.kind == .object else { return .object(0) }
            let key = vm.stringValue(of: vm.handle(args, 1))
            return .object(json.member(key) ?? 0)
        }
    }

    private static func sweepSplit(millis: Int64) -> (seconds: Int64, nanoseconds: Int32) {
        let divided = millis.quotientAndRemainder(dividingBy: 1000)
        let seconds = divided.remainder < 0 ? divided.quotient - 1 : divided.quotient
        let remainder = divided.remainder < 0 ? divided.remainder + 1000 : divided.remainder
        return (seconds, Int32(remainder * 1_000_000))
    }

    private func sweepInstant(from text: String, fallbackMillis: Int64) -> (seconds: Int64, nanoseconds: Int32) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let value = Int64(trimmed) {
            let scaled: Int64
            if trimmed.count > 12 {
                scaled = value
            } else {
                let product = value.multipliedReportingOverflow(by: 1000)
                scaled = product.overflow ? (value < 0 ? .min : .max) : product.partialValue
            }
            return Self.sweepSplit(millis: scaled)
        }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        var date = formatter.date(from: trimmed)
        if date == nil {
            formatter.formatOptions = [.withInternetDateTime]
            date = formatter.date(from: trimmed)
        }
        if let date {
            return Self.sweepSplit(millis: javaInt64((date.timeIntervalSince1970 * 1000).rounded()))
        }
        return Self.sweepSplit(millis: fallbackMillis)
    }

    // MARK: - Kotlin, time and ranges

    private func installSweepKotlinAndTimeStandIns() {
        for owner in ["kotlin.coroutines.CompletableJob", "kotlinx.coroutines.CompletableJob", "kotlinx.coroutines.Job", "kotlinx.coroutines.CoroutineDispatcher", "kotlin.coroutines.CoroutineContext", "kotlin.coroutines.CoroutineContext$Element"] {
            register("\(owner).plus(Lkotlin/coroutines/CoroutineContext;)Lkotlin/coroutines/CoroutineContext;") { vm, args in
                let receiver = vm.handle(args, 0)
                let other = vm.handle(args, 1)
                return .object(receiver != 0 ? receiver : other)
            }
        }
        register("kotlinx.coroutines.sync.Semaphore.acquire(Lkotlin/coroutines/Continuation;)Ljava/lang/Object;") { vm, _ in
            .object(vm.allocateForeign("kotlin.Unit", NSNull()))
        }
        register("kotlinx.coroutines.sync.Semaphore.release()V") { _, _ in .void }

        // launch { … }: the block runs here and now, and the job it would have
        // returned is already done.
        register("kotlinx.coroutines.SupervisorKt.SupervisorJob$default(Lkotlinx/coroutines/Job;ILjava/lang/Object;)Lkotlinx/coroutines/CompletableJob;") { vm, _ in
            .object(vm.allocateForeign("kotlinx.coroutines.Job", NativeDeferred()))
        }
        for key in [
            "kotlinx.coroutines.DelayKt.delay-VtjQ1oo(JLkotlin/coroutines/Continuation;)Ljava/lang/Object;",
            "kotlinx.coroutines.DelayKt.delay(JLkotlin/coroutines/Continuation;)Ljava/lang/Object;",
        ] {
            register(key) { vm, _ in
                if vm.launchDepth > 0 {
                    vm.launchDelayCount += 1
                    if vm.launchDelayCount > 64 {
                        if vm.suspendedHandle == 0 {
                            vm.suspendedHandle = vm.runtimeInstance("kotlin.coroutines.intrinsics.CoroutineSingletons")
                        }
                        return .object(vm.suspendedHandle)
                    }
                }
                return .object(vm.allocateForeign("kotlin.Unit", NSNull()))
            }
        }

        register("kotlin.Lazy.isInitialized()Z") { vm, args in
            .int(vm.payload(at: vm.handle(args, 0), as: NativeLazy.self)?.value != nil ? 1 : 0)
        }
        register("kotlin.Result.unbox-impl()Ljava/lang/Object;") { vm, args in
            if let box = vm.payload(at: vm.handle(args, 0), as: NativeBox.self) {
                return .object(box.bits)
            }
            return .object(vm.handle(args, 0))
        }

        register("kotlin.ranges.OpenEndRange.contains(Ljava/lang/Comparable;)Z") { vm, args in
            guard let range = vm.payload(at: vm.handle(args, 0), as: NativePair.self) else { return .int(0) }
            let value = vm.handle(args, 1)
            let afterStart = vm.javaCompareHandles(value, range.first) >= 0
            let beforeEnd = vm.javaCompareHandles(value, range.second) < 0
            return .int(afterStart && beforeEnd ? 1 : 0)
        }

        let base64 = "kotlin.io.encoding.Base64"
        register("\(base64)$Default.getUrlSafe()Lkotlin/io/encoding/Base64;") { vm, _ in
            .object(vm.allocateForeign(base64, NativeBox(1)))
        }
        register("\(base64)$Default.getUrlSafeNoPadding()Lkotlin/io/encoding/Base64;") { vm, _ in
            .object(vm.allocateForeign(base64, NativeBox(3)))
        }
        register("\(base64)$Default.getDefault()Lkotlin/io/encoding/Base64;") { vm, _ in
            .object(vm.allocateForeign(base64, NativeBox(0)))
        }
        register("\(base64).withPadding(Lkotlin/io/encoding/Base64$PaddingOption;)Lkotlin/io/encoding/Base64;") { vm, args in
            let marker = vm.payload(at: vm.handle(args, 0), as: NativeBox.self)?.bits ?? 0
            let option = vm.payload(at: vm.handle(args, 1), as: NativeEnum.self)?.name.uppercased() ?? ""
            let urlSafe = marker & 1
            let noPadding = option.contains("ABSENT") ? UInt32(2) : 0
            return .object(vm.allocateForeign(base64, NativeBox(urlSafe | noPadding)))
        }
        register("\(base64).encode$default(Lkotlin/io/encoding/Base64;[BIIILjava/lang/Object;)Ljava/lang/String;") { vm, args in
            guard case .array(let array)? = vm.object(at: vm.handle(args, 1)) else { return .object(vm.stringHandle("")) }
            let flags = Int(vm.int(args, 4))
            let offset = (flags & 2) != 0 ? 0 : Int(vm.int(args, 2))
            let length = (flags & 4) != 0 ? array.words.count - offset : Int(vm.int(args, 3))
            let start = min(max(offset, 0), array.words.count)
            let end = min(start + max(length, 0), array.words.count)
            let data = Data(array.words[start..<end].map { UInt8(truncatingIfNeeded: $0) })
            let marker = vm.payload(at: vm.handle(args, 0), as: NativeBox.self)?.bits ?? 0
            var text = sweepBase64(data, urlSafe: (marker & 1) != 0)
            if (marker & 2) != 0 { text = text.replacingOccurrences(of: "=", with: "") }
            return .object(vm.stringHandle(text))
        }
        register("\(base64).decode$default(Lkotlin/io/encoding/Base64;Ljava/lang/CharSequence;IIILjava/lang/Object;)[B") { vm, args in
            let text = vm.broadSequenceText(vm.handle(args, 1))
            return .object(vm.byteArray(sweepBase64Data(text)))
        }

        let hexBuilder = "kotlin.text.HexFormat$Builder"
        let hexBytesBuilder = "kotlin.text.HexFormat$BytesHexFormat$Builder"
        register("\(hexBuilder).getBytes()Lkotlin/text/HexFormat$BytesHexFormat$Builder;") { vm, _ in
            .object(vm.allocateForeign(hexBytesBuilder, NSNull()))
        }
        for method in ["setByteSeparator", "setBytePrefix", "setByteSuffix", "setGroupSeparator"] {
            register("\(hexBytesBuilder).\(method)(Ljava/lang/String;)V") { _, _ in .void }
            register("\(hexBytesBuilder).\(method)(Ljava/lang/String;)Lkotlin/text/HexFormat$BytesHexFormat$Builder;") { vm, args in
                .object(vm.handle(args, 0))
            }
        }
        for method in ["setBytesPerGroup", "setBytesPerLine"] {
            register("\(hexBytesBuilder).\(method)(I)V") { _, _ in .void }
            register("\(hexBytesBuilder).\(method)(I)Lkotlin/text/HexFormat$BytesHexFormat$Builder;") { vm, args in
                .object(vm.handle(args, 0))
            }
        }
        register("\(hexBytesBuilder).build()Lkotlin/text/HexFormat;") { vm, _ in
            .object(vm.allocateForeign("kotlin.text.HexFormat", NSNull()))
        }
        register("\(hexBuilder).<init>()V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("HexFormat.Builder.<init>") }
            vm.foreign[vm.handle(args, 0)] = NativeSweepHexFormatBuilder()
            return .void
        }
        register("\(hexBuilder).setUpperCase(Z)V") { vm, args in
            vm.payload(at: vm.handle(args, 0), as: NativeSweepHexFormatBuilder.self)?.upperCase = vm.int(args, 1) != 0
            return .void
        }
        register("\(hexBuilder).setUpperCase(Z)Lkotlin/text/HexFormat$Builder;") { vm, args in
            vm.payload(at: vm.handle(args, 0), as: NativeSweepHexFormatBuilder.self)?.upperCase = vm.int(args, 1) != 0
            return .object(vm.handle(args, 0))
        }
        register("\(hexBuilder).setLowerCase(Z)V") { vm, args in
            vm.payload(at: vm.handle(args, 0), as: NativeSweepHexFormatBuilder.self)?.upperCase = vm.int(args, 1) == 0
            return .void
        }
        register("\(hexBuilder).setLowerCase(Z)Lkotlin/text/HexFormat$Builder;") { vm, args in
            vm.payload(at: vm.handle(args, 0), as: NativeSweepHexFormatBuilder.self)?.upperCase = vm.int(args, 1) == 0
            return .object(vm.handle(args, 0))
        }
        register("\(hexBuilder).setDigits(Ljava/lang/String;)V") { _, _ in .void }
        register("\(hexBuilder).setDigits(Ljava/lang/String;)Lkotlin/text/HexFormat$Builder;") { vm, args in
            return .object(vm.handle(args, 0))
        }
        register("\(hexBuilder).setPrefix(Ljava/lang/String;)V") { _, _ in .void }
        register("\(hexBuilder).setSuffix(Ljava/lang/String;)V") { _, _ in .void }
        register("\(hexBuilder).setBytePrefix(Ljava/lang/String;)V") { _, _ in .void }
        register("\(hexBuilder).setByteSuffix(Ljava/lang/String;)V") { _, _ in .void }
        register("\(hexBuilder).setGroupSeparator(Ljava/lang/String;)V") { _, _ in .void }
        register("\(hexBuilder).setBytesPerGroup(I)V") { _, _ in .void }
        register("\(hexBuilder).setBytesPerLine(I)V") { _, _ in .void }
        register("\(hexBuilder).build()Lkotlin/text/HexFormat;") { vm, args in
            .object(vm.allocateForeign("kotlin.text.HexFormat", NSNull()))
        }
        register("kotlin.text.HexFormat$Companion.getDefault()Lkotlin/text/HexFormat;") { vm, _ in
            .object(vm.allocateForeign("kotlin.text.HexFormat", NSNull()))
        }
        register("kotlin.text.HexFormat$Companion.builder()Lkotlin/text/HexFormat$Builder;") { vm, _ in
            .object(vm.allocateForeign(hexBuilder, NativeSweepHexFormatBuilder()))
        }
        register("kotlin.text.HexFormatKt.HexFormat(Lkotlin/jvm/functions/Function1;)Lkotlin/text/HexFormat;") { vm, args in
            let builder = vm.allocateForeign(hexBuilder, NativeSweepHexFormatBuilder())
            if vm.handle(args, 0) != 0 {
                _ = try? vm.call(method: "invoke", descriptor: "(Ljava/lang/Object;)Ljava/lang/Object;", on: vm.handle(args, 0), arguments: [.object(builder)])
            }
            return .object(vm.allocateForeign("kotlin.text.HexFormat", NSNull()))
        }

        register("kotlin.text.Regex.find(Ljava/lang/CharSequence;I)Lkotlin/text/MatchResult;") { vm, args in
            guard let regex = vm.payload(at: vm.handle(args, 0), as: NativeRegex.self),
                  let expression = regex.regex else {
                throw InterpreterError.malformed("Regex.find without a pattern")
            }
            let input = vm.broadSequenceText(vm.handle(args, 1))
            let start = max(Int(vm.int(args, 2)), 0)
            let units = Array(input.utf16)
            let clamped = min(start, units.count)
            guard let match = expression.firstMatch(in: input, range: NSRange(location: clamped, length: units.count - clamped)) else {
                return .object(0)
            }
            let groups = (0..<match.numberOfRanges).map { index -> String in
                guard let range = Range(match.range(at: index), in: input) else { return "" }
                return String(input[range])
            }
            return .object(vm.allocateForeign(
                "kotlin.text.MatchResult",
                NativeMatchResult(groups, namedGroups: regex.namedGroups, range: match.range)
            ))
        }

        let uuid = "kotlin.uuid.Uuid"
        register("\(uuid).toHexString()Ljava/lang/String;") { vm, args in
            let text = vm.payload(at: vm.handle(args, 0), as: String.self) ?? ""
            return .object(vm.stringHandle(text.replacingOccurrences(of: "-", with: "")))
        }
        register("\(uuid)$Companion.random()Lkotlin/uuid/Uuid;") { vm, _ in
            .object(vm.allocateForeign(uuid, UUID().uuidString.lowercased()))
        }
        register("\(uuid)$Companion.parse(Ljava/lang/String;)Lkotlin/uuid/Uuid;") { vm, args in
            .object(vm.allocateForeign(uuid, vm.text(args, 1).lowercased()))
        }

        let dayOfWeek = "java.time.DayOfWeek"
        register("\(dayOfWeek).getValue()I") { vm, args in
            .int(Int32(vm.sweepWeekdayNumber(vm.payload(at: vm.handle(args, 0), as: NativeEnum.self))))
        }
        register("\(dayOfWeek).ordinal()I") { vm, args in
            let value = vm.sweepWeekdayNumber(vm.payload(at: vm.handle(args, 0), as: NativeEnum.self))
            return .int(Int32(value - 1))
        }
        register("\(dayOfWeek).getDisplayName(Ljava/time/format/TextStyle;Ljava/util/Locale;)Ljava/lang/String;") { vm, args in
            let weekday = vm.sweepWeekdayNumber(vm.payload(at: vm.handle(args, 0), as: NativeEnum.self))
            let style = vm.payload(at: vm.handle(args, 1), as: NativeEnum.self)?.name ?? "FULL"
            let locale = vm.localeTag(vm.handle(args, 2)) ?? "en"
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: locale)
            formatter.dateFormat = style == "SHORT" ? "EEE" : (style == "NARROW" ? "EEEEE" : "EEEE")
            let base = Date(timeIntervalSince1970: 1_704_067_200) // Monday, 1 January 2024, UTC.
            let date = base.addingTimeInterval(Double(max(weekday - 1, 0)) * 86_400)
            return .object(vm.stringHandle(formatter.string(from: date)))
        }
        register("java.time.temporal.WeekFields.dayOfWeek()Ljava/time/temporal/TemporalField;") { vm, _ in
            .object(vm.enumConstant(owner: "java.time.temporal.ChronoField", names: ["DAY_OF_WEEK"], wanted: "DAY_OF_WEEK"))
        }
        register("java.time.temporal.WeekFields.of(Ljava/util/Locale;)Ljava/time/temporal/WeekFields;") { vm, _ in
            .object(vm.allocateForeign("java.time.temporal.WeekFields", "ISO"))
        }
        register("java.time.temporal.WeekFields.of(Ljava/time/DayOfWeek;I)Ljava/time/temporal/WeekFields;") { vm, _ in
            .object(vm.allocateForeign("java.time.temporal.WeekFields", "ISO"))
        }
        register("java.time.Month.getValue()I") { vm, args in
            let names = [
                "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE",
                "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER",
            ]
            let payload = vm.payload(at: vm.handle(args, 0), as: NativeEnum.self)
            let name = payload?.name ?? "JANUARY"
            let index = names.firstIndex(of: name) ?? max(Int(payload?.ordinal ?? 1) - 1, 0)
            return .int(Int32(min(index + 1, 12)))
        }

        let formatterBuilder = "java.time.format.DateTimeFormatterBuilder"
        register("\(formatterBuilder).appendValue(Ljava/time/temporal/TemporalField;IILjava/time/format/SignStyle;)Ljava/time/format/DateTimeFormatterBuilder;") { vm, args in
            if let builder = vm.payload(at: vm.handle(args, 0), as: NativeFormatterBuilder.self) {
                let name = vm.payload(at: vm.handle(args, 1), as: NativeEnum.self)?.name ?? ""
                let minimum = Int(vm.int(args, 2))
                let maximum = Int(vm.int(args, 3))
                builder.pattern += Self.fieldPattern(name, width: maximum > 0 ? maximum : minimum)
            }
            return .object(vm.handle(args, 0))
        }
        register("\(formatterBuilder).appendText(Ljava/time/temporal/TemporalField;Ljava/util/Map;)Ljava/time/format/DateTimeFormatterBuilder;") { vm, args in
            if let builder = vm.payload(at: vm.handle(args, 0), as: NativeFormatterBuilder.self) {
                let name = vm.payload(at: vm.handle(args, 1), as: NativeEnum.self)?.name ?? ""
                switch name {
                case "MONTH_OF_YEAR": builder.pattern += "MMM"
                case "DAY_OF_WEEK": builder.pattern += "EEE"
                case "AMPM_OF_DAY": builder.pattern += "a"
                default: builder.pattern += "MMM"
                }
            }
            return .object(vm.handle(args, 0))
        }
        register("\(formatterBuilder).appendLiteral(C)Ljava/time/format/DateTimeFormatterBuilder;") { vm, args in
            if let builder = vm.payload(at: vm.handle(args, 0), as: NativeFormatterBuilder.self) {
                if let scalar = Unicode.Scalar(UInt16(truncatingIfNeeded: vm.int(args, 1))) {
                    builder.pattern += "'" + String(Character(scalar)).replacingOccurrences(of: "'", with: "''") + "'"
                }
            }
            return .object(vm.handle(args, 0))
        }

        register("kotlin.time.Instant.minus-UwyO8pc(Lkotlin/time/Instant;)J") { vm, args in
            let left = vm.payload(at: vm.handle(args, 0), as: NativeInstant.self)
            let right = vm.payload(at: vm.handle(args, 1), as: NativeInstant.self)
            let l = (left?.seconds ?? 0, Int64(left?.nanoseconds ?? 0))
            let r = (right?.seconds ?? 0, Int64(right?.nanoseconds ?? 0))
            let seconds = l.0 &- r.0
            let nanos = l.1 &- r.1
            let total = seconds &* 1_000_000_000 &+ nanos
            return .long(total)
        }
    }

    private func sweepWeekdayNumber(_ value: NativeEnum?) -> Int {
        if let ordinal = value?.ordinal, (1...7).contains(ordinal) { return Int(ordinal) }
        let names = ["MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY", "SUNDAY"]
        if let found = names.firstIndex(of: value?.name.uppercased() ?? "") { return found + 1 }
        return 1
    }

    // MARK: - Utility classes

    private func installSweepUtilityStandIns() {
        for owner in ["java.util.Properties", "java.util.Hashtable"] {
            register("\(owner).get(Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                guard let map = vm.payload(at: vm.handle(args, 0), as: NativeMap.self) else { return .object(0) }
                return .object(map.entries[vm.mapKey(vm.handle(args, 1))] ?? 0)
            }
        }
        for owner in [
            "java.util.Map", "java.util.HashMap", "java.util.LinkedHashMap", "java.util.TreeMap",
            "java.util.Hashtable", "java.util.Properties", "java.util.concurrent.ConcurrentHashMap",
        ] {
            register("\(owner).putIfAbsent(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                guard let map = vm.payload(at: vm.handle(args, 0), as: NativeMap.self) else { return .object(0) }
                let keyHandle = vm.handle(args, 1)
                let key = vm.mapKey(keyHandle)
                if let existing = map.entries[key] {
                    return .object(existing)
                }
                map.entries[key] = vm.handle(args, 2)
                if vm.string(at: keyHandle) == nil { map.keyHandles[key] = keyHandle }
                return .object(0)
            }
            register("\(owner).remove(Ljava/lang/Object;Ljava/lang/Object;)Z") { vm, args in
                guard let map = vm.payload(at: vm.handle(args, 0), as: NativeMap.self) else { return .int(0) }
                let key = vm.mapKey(vm.handle(args, 1))
                guard let value = map.entries[key], vm.javaObjectsEqual(value, vm.handle(args, 2)) else {
                    return .int(0)
                }
                map.entries.removeValue(forKey: key)
                return .int(1)
            }
            register("\(owner).remove(Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                guard let map = vm.payload(at: vm.handle(args, 0), as: NativeMap.self) else { return .object(0) }
                let key = vm.mapKey(vm.handle(args, 1))
                let previous = map.entries.removeValue(forKey: key) ?? 0
                return .object(previous)
            }
            register("\(owner).putAll(Ljava/util/Map;)V") { vm, args in
                guard let target = vm.payload(at: vm.handle(args, 0), as: NativeMap.self),
                      let source = vm.payload(at: vm.handle(args, 1), as: NativeMap.self) else { return .void }
                for (key, value) in source.entries {
                    target.entries[key] = value
                    if let keyHandle = source.keyHandles[key] { target.keyHandles[key] = keyHandle }
                }
                return .void
            }
        }
        for owner in [
            "java.util.AbstractList", "java.util.ArrayList", "java.util.LinkedList", "java.util.List",
            "java.util.Vector", "java.util.concurrent.CopyOnWriteArrayList",
        ] {
            register("\(owner).subList(II)Ljava/util/List;") { vm, args in
                guard let list = vm.payload(at: vm.handle(args, 0), as: NativeList.self) else {
                    return .object(vm.listHandle([]))
                }
                let from = max(min(Int(vm.int(args, 1)), list.items.count), 0)
                let to = max(min(Int(vm.int(args, 2)), list.items.count), from)
                return .object(vm.listHandle(Array(list.items[from..<to])))
            }
        }

        register("java.util.Comparator.reversed()Ljava/util/Comparator;") { vm, args in
            .object(vm.allocateForeign(
                "yomu.ReversedComparator",
                NativeComparatorBox(reverse: true, base: vm.handle(args, 0))
            ))
        }
        register("yomu.ReversedComparator.compare(Ljava/lang/Object;Ljava/lang/Object;)I") { vm, args in
            let box = vm.payload(at: vm.handle(args, 0), as: NativeComparatorBox.self)
            let order = vm.javaCompareHandles(vm.handle(args, 1), vm.handle(args, 2), comparator: box?.base ?? 0)
            return .int(-order)
        }
        for (owner, isLong) in [("java.lang.Integer", false), ("java.lang.Long", true)] {
            register("\(owner).compareTo(Ljava/lang/Object;)I") { vm, args in
                let handle = vm.handle(args, 0)
                let other = vm.handle(args, 1)
                if isLong {
                    let left = vm.longOf(handle)
                    let right = vm.longOf(other)
                    return .int(left == right ? 0 : (left < right ? -1 : 1))
                }
                let left = vm.intOf(handle)
                let right = vm.intOf(other)
                return .int(left == right ? 0 : (left < right ? -1 : 1))
            }
        }

        register("eu.kanade.tachiyomi.network.HttpException.<init>(I)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("HttpException.<init>") }
            let code = vm.int(args, 1)
            vm.foreign[vm.handle(args, 0)] = NativeSweepHttpException(code: code, message: "HTTP \(code)")
            return .void
        }
        register("eu.kanade.tachiyomi.network.HttpException.<init>(ILjava/lang/String;)V") { vm, args in
            guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("HttpException.<init>") }
            let code = vm.int(args, 1)
            vm.foreign[vm.handle(args, 0)] = NativeSweepHttpException(
                code: code,
                message: vm.string(at: vm.handle(args, 2)) ?? "HTTP \(code)"
            )
            return .void
        }
        register("eu.kanade.tachiyomi.network.HttpException.getCode()I") { vm, args in
            let handle = vm.handle(args, 0)
            if let error = vm.payload(at: handle, as: NativeSweepHttpException.self) {
                return .int(error.code)
            }
            let message = vm.payload(at: handle, as: NativeThrowable.self)?.message ?? ""
            if let range = message.range(of: "HTTP ") {
                let digits = message[range.upperBound...].prefix { $0.isNumber }
                return .int(Int32(digits) ?? 0)
            }
            return .int(0)
        }
        register("eu.kanade.tachiyomi.network.HttpException.getMessage()Ljava/lang/String;") { vm, args in
            let handle = vm.handle(args, 0)
            if let error = vm.payload(at: handle, as: NativeSweepHttpException.self) {
                return .object(vm.stringHandle(error.message))
            }
            if let error = vm.payload(at: handle, as: NativeThrowable.self) {
                return .object(vm.stringHandle(error.message ?? ""))
            }
            return .object(vm.stringHandle(""))
        }

        let torrent = "eu.kanade.tachiyomi.torrentutils.TorrentUtils"
        let info = "eu.kanade.tachiyomi.torrentutils.model.TorrentInfo"
        register("\(torrent).getTorrentInfo(Ljava/lang/String;Ljava/lang/String;)L\(info.replacingOccurrences(of: ".", with: "/"));") { vm, args in
            .object(vm.sweepTorrentInfo(vm, url: vm.text(args, 0), name: vm.text(args, 1)))
        }
        register("\(torrent).getTorrentInfo(Ljava/lang/String;)L\(info.replacingOccurrences(of: ".", with: "/"));") { vm, args in
            .object(vm.sweepTorrentInfo(vm, url: vm.text(args, 0), name: vm.text(args, 0)))
        }
        for method in [
            "getStreamUrl", "getTorrentUrl", "getMagnetUrl", "getMagnet", "getUrl",
        ] {
            register("\(info).\(method)()Ljava/lang/String;") { vm, args in
                let value = vm.payload(at: vm.handle(args, 0), as: NativeSweepTorrentInfo.self)?.url ?? ""
                return .object(vm.stringHandle(value))
            }
        }
        for method in ["getName", "getTitle", "getFilename", "getFileName"] {
            register("\(info).\(method)()Ljava/lang/String;") { vm, args in
                let value = vm.payload(at: vm.handle(args, 0), as: NativeSweepTorrentInfo.self)?.name ?? ""
                return .object(vm.stringHandle(value))
            }
        }
        register("\(info).getFiles()Ljava/util/List;") { vm, _ in
            .object(vm.listHandle([]))
        }
        register("\(info).getSize()J") { vm, _ in .long(0) }
        register("\(info).getHash()Ljava/lang/String;") { vm, _ in .object(vm.stringHandle("")) }
    }

    private func sweepTorrentInfo(_ vm: VirtualMachine, url: String, name: String) -> UInt32 {
        let handle = vm.allocateForeign(
            "eu.kanade.tachiyomi.torrentutils.model.TorrentInfo",
            NativeSweepTorrentInfo(url: url, name: name)
        )
        let owner = "eu.kanade.tachiyomi.torrentutils.model.TorrentInfo"
        for field in ["url", "streamUrl", "torrentUrl", "magnet", "name", "title", "filename"] {
            guard let index = vm.fieldReferenceIndex(owner: owner, name: field) else { continue }
            let value = ["name", "title", "filename"].contains(field) ? name : url
            try? vm.setField(index, on: handle, to: vm.stringHandle(value))
        }
        return handle
    }
}

private func sweepBase64(_ data: Data, urlSafe: Bool) -> String {
    var text = data.base64EncodedString()
    if urlSafe {
        text = text
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
    }
    return text
}

private func sweepBase64Data(_ text: String) -> Data {
    var normalized = text.filter { !$0.isWhitespace }
        .replacingOccurrences(of: "-", with: "+")
        .replacingOccurrences(of: "_", with: "/")
    let padding = (4 - normalized.count % 4) % 4
    if padding > 0 { normalized += String(repeating: "=", count: padding) }
    return Data(base64Encoded: normalized, options: .ignoreUnknownCharacters) ?? Data()
}
