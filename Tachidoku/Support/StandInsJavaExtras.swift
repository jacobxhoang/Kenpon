//
//  StandInsJavaExtras.swift
//  Tachidoku
//
//  The Java and Kotlin library calls the newer KeiSource extensions make that
//  the older stand-ins did not cover: 64-bit counters, byte buffers, unsigned
//  byte arrays, ranges of longs, a few string and collection helpers, and the
//  timing helpers the coroutine bridges use.
//

import Foundation

/// A 64-bit counter, as java.util.concurrent.atomic.AtomicLong keeps one.
final class NativeAtomicLong {
    var value: Int64

    init(_ value: Int64) {
        self.value = value
    }
}

/// A byte array with a read cursor, as a java.nio.ByteBuffer keeps one.
final class NativeByteBuffer {
    var data: Data
    var position = 0
    var limitValue: Int?
    var littleEndian = false

    init(_ data: Data) {
        self.data = data
    }

    var limit: Int {
        get { min(limitValue ?? data.count, data.count) }
        set { limitValue = min(max(newValue, 0), data.count) }
    }

    var capacity: Int {
        data.count
    }

    var remaining: Int {
        max(limit - position, 0)
    }

    /// Explicit writes beyond this length are dropped instead of allocating gigabytes.
    static let maxLength = 16_000_000

    func readByte(at index: Int) -> UInt8 {
        guard data.indices.contains(index) else { return 0 }
        return data[data.startIndex + index]
    }

    func readBytes(at index: Int, count: Int) -> Data {
        guard count > 0, index >= 0, index < data.count else { return Data() }
        let end = index + min(count, data.count - index)
        return data.subdata(in: index..<end)
    }

    func writeByte(_ byte: UInt8, at index: Int) {
        guard index >= 0, index < Self.maxLength else { return }
        if index < data.count {
            data[index] = byte
        } else {
            if index > data.count { data.append(contentsOf: Array(repeating: 0, count: index - data.count)) }
            data.append(byte)
        }
    }

    func writeBytes(_ bytes: [UInt8], at index: Int) {
        for (offset, byte) in bytes.enumerated() {
            writeByte(byte, at: index + offset)
        }
    }

    func integer(size: Int, at index: Int) -> Int64 {
        let bytes = Array(readBytes(at: index, count: size))
        if bytes.count < size { return 0 }
        var value: UInt64 = 0
        let ordered = littleEndian ? bytes.reversed() : bytes
        for byte in ordered { value = (value << 8) | UInt64(byte) }
        return Int64(bitPattern: value)
    }

    func writeInteger(_ value: Int64, size: Int, at index: Int) {
        var bytes: [UInt8] = []
        for shift in stride(from: (size - 1) * 8, through: 0, by: -8) {
            bytes.append(UInt8(truncatingIfNeeded: UInt64(bitPattern: value) >> UInt64(shift)))
        }
        if littleEndian { bytes.reverse() }
        writeBytes(bytes, at: index)
    }
}

/// A boxed Kotlin UByteArray: the byte array it stands for.
final class NativeUByteArray {
    let array: UInt32

    init(_ array: UInt32) {
        self.array = array
    }
}

/// A Kotlin property reference's name, kept for reflection's getName().
final class NativePropertyRefName {
    let name: String

    init(_ name: String) {
        self.name = name
    }
}

/// A LongRange: the bounds Hitomi's byte-range reads ask for.
final class NativeLongRange {
    let first: Int64
    let last: Int64

    init(first: Int64, last: Int64) {
        self.first = first
        self.last = last
    }
}

extension VirtualMachine {
    func installJavaExtraStandIns() {
        installAtomicLongStandIns()
        installByteBufferStandIns()
        installKotlinArrayExtras()
        installKotlinTextExtrasForNewSources()
        installKotlinCollectionExtrasForNewSources()
        installTimingExtras()
        installMapKeyStandIns()
        installRangeIterableStandIns()
        installClassForNameCheck()
        installHeadersFromBuilder()
        for owner in [
            "kotlin.reflect.KProperty", "kotlin.jvm.internal.PropertyReference",
            "kotlin.jvm.internal.PropertyReference0Impl", "kotlin.jvm.internal.PropertyReference1Impl",
            "kotlin.jvm.internal.PropertyReference2Impl", "kotlin.jvm.internal.MutablePropertyReference0Impl",
            "kotlin.jvm.internal.MutablePropertyReference1Impl", "kotlin.jvm.internal.MutablePropertyReference2Impl",
        ] {
            register("\(owner).getName()Ljava/lang/String;") { vm, args in
                let name = vm.payload(at: vm.handle(args, 0), as: NativePropertyRefName.self)?.name ?? ""
                return .object(vm.stringHandle(name))
            }
        }
    }

    private func installRangeIterableStandIns() {
        for owner in [
            "kotlin.ranges.IntRange", "kotlin.ranges.IntProgression",
            "kotlin.ranges.CharRange", "kotlin.ranges.CharProgression",
            "kotlin.ranges.LongRange", "kotlin.ranges.ClosedRange",
        ] {
            Self.librarySupertypes[owner] = ["java.lang.Iterable"]
        }
        for owner in ["java.lang.Iterable", "kotlin.collections.Iterable"] {
            register("\(owner).iterator()Ljava/util/Iterator;") { vm, args in
                let handle = vm.handle(args, 0)
                if let list = vm.payload(at: handle, as: NativeList.self) {
                    return .object(vm.allocateForeign("java.util.Iterator", NativeIterator(list.items)))
                }
                if let range = vm.payload(at: handle, as: NativeRange.self) {
                    let iterator = NativeRangeIterator(first: range.first, last: range.last, step: range.step)
                    return .object(vm.allocateForeign("kotlin.ranges.IntProgressionIterator", iterator))
                }
                if let longRange = vm.payload(at: handle, as: NativeLongRange.self) {
                    let items = self.swiftRange(longRange).map { vm.boxedLong($0) }
                    return .object(vm.allocateForeign("java.util.Iterator", NativeIterator(items)))
                }
                if let map = vm.payload(at: handle, as: NativeMap.self) {
                    let entries = map.entries.map { key, value in
                        vm.allocateForeign(
                            "java.util.Map$Entry",
                            NativeMapEntry(key: map.keyHandles[key] ?? vm.stringHandle(key), value: value)
                        )
                    }
                    return .object(vm.allocateForeign("java.util.Iterator", NativeIterator(entries)))
                }
                if let sequence = vm.payload(at: handle, as: NativeSequence.self) {
                    return .object(vm.allocateForeign("java.util.Iterator", NativeIterator(sequence.items)))
                }
                if case .array(let array)? = vm.object(at: handle) {
                    return .object(vm.allocateForeign("java.util.Iterator", NativeIterator(array.words)))
                }
                return .object(vm.allocateForeign("java.util.Iterator", NativeIterator([])))
            }
        }
    }

    private func swiftRange(_ range: NativeLongRange) -> [Int64] {
        guard range.first <= range.last else { return [] }
        var values: [Int64] = []
        var value = range.first
        while value <= range.last, values.count < 1_000_000 {
            values.append(value)
            value &+= 1
        }
        return values
    }

    /// The key a map entry is stored under: a string as itself, and a boxed number,
    /// boolean, char or enum by its value, so maps keyed by Int find their entries.
    func mapKey(_ handle: UInt32) -> String {
        guard handle != 0 else { return "null" }
        if let text = string(at: handle) { return text }
        if let box = payload(at: handle, as: NativeBox.self), let object = object(at: handle) {
            switch runtimeClassName(of: object) {
            case "java.lang.Boolean": return "#b\(box.bits != 0 ? 1 : 0)"
            case "java.lang.Character": return "#c\(box.bits)"
            default: return "#i\(Int32(bitPattern: box.bits))"
            }
        }
        if let box = payload(at: handle, as: NativeLongBox.self) { return "#l\(box.value)" }
        if let box = payload(at: handle, as: NativeDoubleBox.self) { return "#d\(box.value)" }
        if let value = payload(at: handle, as: NativeEnum.self) { return "#e\(value.name)" }
        if let json = jsonElement(at: handle) { return "#j\(jsonText(from: handle))" }
        // A SerialDescriptor is keyed by the object itself in the proto schema cache:
        // two list descriptors share the serial name "kotlin.collections.ArrayList"
        // while their element descriptors differ.
        if payload(at: handle, as: NativeSerialDescriptor.self) != nil { return "#d\(handle)" }
        return "#o\(stringValue(of: handle))"
    }

    /// Stores an entry under the key object the package passed, keeping that
    /// object so keySet and entrySet hand back the same kind of key.
    func setMapEntry(_ map: NativeMap, key: UInt32, value: UInt32) {
        let text = mapKey(key)
        map.entries[text] = value
        if string(at: key) == nil {
            map.keyHandles[text] = key
        } else {
            map.keyHandles[text] = nil
        }
    }

    private func installMapKeyStandIns() {
        let owners = [
            "java.util.Map", "java.util.HashMap", "java.util.LinkedHashMap",
            "java.util.TreeMap", "java.util.EnumMap", "java.util.IdentityHashMap",
            "java.util.concurrent.ConcurrentHashMap", "kotlin.collections.MapBuilder",
        ]
        for owner in owners {
            register("\(owner).get(Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).get")
                let key = vm.mapKey(vm.handle(args, 1))
                return .object(map.entries[key] ?? 0)
            }
            register("\(owner).getOrDefault(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).getOrDefault")
                return .object(map.entries[vm.mapKey(vm.handle(args, 1))] ?? vm.handle(args, 2))
            }
            register("\(owner).containsKey(Ljava/lang/Object;)Z") { vm, args in
                let map = try vm.map(args, 0, "\(owner).containsKey")
                return .int(map.entries[vm.mapKey(vm.handle(args, 1))] != nil ? 1 : 0)
            }
            register("\(owner).put(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).put")
                let keyHandle = vm.handle(args, 1)
                let key = vm.mapKey(keyHandle)
                let previous = map.entries[key] ?? 0
                map.entries[key] = vm.handle(args, 2)
                if vm.string(at: keyHandle) == nil { map.keyHandles[key] = keyHandle }
                return .object(previous)
            }
            register("\(owner).putIfAbsent(Ljava/lang/Object;Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).putIfAbsent")
                let keyHandle = vm.handle(args, 1)
                let key = vm.mapKey(keyHandle)
                if let existing = map.entries[key] { return .object(existing) }
                map.entries[key] = vm.handle(args, 2)
                if vm.string(at: keyHandle) == nil { map.keyHandles[key] = keyHandle }
                return .object(0)
            }
            register("\(owner).remove(Ljava/lang/Object;)Ljava/lang/Object;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).remove")
                let key = vm.mapKey(vm.handle(args, 1))
                map.keyHandles[key] = nil
                return .object(map.entries.removeValue(forKey: key) ?? 0)
            }
            register("\(owner).entrySet()Ljava/util/Set;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).entrySet")
                let entries = map.entries.map { key, value in
                    vm.allocateForeign(
                        "java.util.Map$Entry",
                        NativeMapEntry(key: map.keyHandles[key] ?? vm.stringHandle(key), value: value)
                    )
                }
                return .object(vm.listHandle(entries))
            }
            register("\(owner).keySet()Ljava/util/Set;") { vm, args in
                let map = try vm.map(args, 0, "\(owner).keySet")
                let keys = map.entries.keys.map { key in
                    map.keyHandles[key] ?? vm.stringHandle(key)
                }
                return .object(vm.listHandle(keys))
            }
        }
    }

    // MARK: - Atomics

    private func installAtomicLongStandIns() {
        let owner = "java.util.concurrent.atomic.AtomicLong"
        for descriptor in ["()V", "(J)V"] {
            register("\(owner).<init>\(descriptor)") { vm, args in
                guard vm.handle(args, 0) != 0 else { throw InterpreterError.nullReference("AtomicLong.<init>") }
                let initial: Int64 = descriptor == "(J)V" ? vm.long(args, 1) : 0
                vm.foreign[vm.handle(args, 0)] = NativeAtomicLong(initial)
                return .void
            }
        }
        register("\(owner).get()J") { vm, args in
            .long(vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self)?.value ?? 0)
        }
        register("\(owner).set(J)V") { vm, args in
            vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self)?.value = vm.long(args, 1)
            return .void
        }
        register("\(owner).getAndSet(J)J") { vm, args in
            guard let counter = vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self) else { return .long(0) }
            let previous = counter.value
            counter.value = vm.long(args, 1)
            return .long(previous)
        }
        register("\(owner).incrementAndGet()J") { vm, args in
            guard let counter = vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self) else { return .long(1) }
            counter.value = counter.value &+ 1
            return .long(counter.value)
        }
        register("\(owner).decrementAndGet()J") { vm, args in
            guard let counter = vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self) else { return .long(-1) }
            counter.value = counter.value &- 1
            return .long(counter.value)
        }
        register("\(owner).addAndGet(J)J") { vm, args in
            guard let counter = vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self) else { return .long(0) }
            counter.value = counter.value &+ vm.long(args, 1)
            return .long(counter.value)
        }
        register("\(owner).getAndIncrement()J") { vm, args in
            guard let counter = vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self) else { return .long(0) }
            let previous = counter.value
            counter.value = previous &+ 1
            return .long(previous)
        }
        register("\(owner).compareAndSet(JJ)Z") { vm, args in
            guard let counter = vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self) else { return .int(0) }
            if counter.value == vm.long(args, 1) {
                counter.value = vm.long(args, 3)
                return .int(1)
            }
            return .int(0)
        }
        register("\(owner).toString()Ljava/lang/String;") { vm, args in
            .object(vm.stringHandle(String(vm.payload(at: vm.handle(args, 0), as: NativeAtomicLong.self)?.value ?? 0)))
        }

        let atomicBoolean = "java.util.concurrent.atomic.AtomicBoolean"
        register("\(atomicBoolean).set(Z)V") { vm, args in
            vm.foreign[vm.handle(args, 0)] = NativeBox(vm.int(args, 1) != 0 ? 1 : 0)
            return .void
        }
        register("\(atomicBoolean).get()Z") { vm, args in
            .int((vm.payload(at: vm.handle(args, 0), as: NativeBox.self)?.bits ?? 0) != 0 ? 1 : 0)
        }
        register("\(atomicBoolean).getAndSet(Z)Z") { vm, args in
            let previous = (vm.payload(at: vm.handle(args, 0), as: NativeBox.self)?.bits ?? 0) != 0
            vm.foreign[vm.handle(args, 0)] = NativeBox(vm.int(args, 1) != 0 ? 1 : 0)
            return .int(previous ? 1 : 0)
        }
        register("\(atomicBoolean).compareAndSet(ZZ)Z") { vm, args in
            let current = (vm.payload(at: vm.handle(args, 0), as: NativeBox.self)?.bits ?? 0) != 0
            if current == (vm.int(args, 1) != 0) {
                vm.foreign[vm.handle(args, 0)] = NativeBox(vm.int(args, 2) != 0 ? 1 : 0)
                return .int(1)
            }
            return .int(0)
        }
    }

    // MARK: - ByteBuffer

    private func installByteBufferStandIns() {
        Self.librarySupertypes["java.nio.Buffer"] = []
        Self.librarySupertypes["java.nio.ByteBuffer"] = ["java.nio.Buffer"]

        register("java.nio.ByteBuffer.wrap([B)Ljava/nio/ByteBuffer;") { vm, args in
            var data = Data()
            if case .array(let array)? = vm.object(at: vm.handle(args, 0)) {
                data = Data(array.words.map { UInt8(truncatingIfNeeded: $0) })
            }
            return .object(vm.allocateForeign("java.nio.ByteBuffer", NativeByteBuffer(data)))
        }
        register("java.nio.ByteBuffer.allocate(I)Ljava/nio/ByteBuffer;") { vm, args in
            let count = max(Int(vm.int(args, 0)), 0)
            guard count <= NativeByteBuffer.maxLength else {
                throw InterpreterError.javaException("OutOfMemoryError: buffer is too large")
            }
            return .object(vm.allocateForeign("java.nio.ByteBuffer", NativeByteBuffer(Data(count: count))))
        }
        register("java.nio.ByteBuffer.allocateDirect(I)Ljava/nio/ByteBuffer;") { vm, args in
            let count = max(Int(vm.int(args, 0)), 0)
            guard count <= NativeByteBuffer.maxLength else {
                throw InterpreterError.javaException("OutOfMemoryError: buffer is too large")
            }
            return .object(vm.allocateForeign("java.nio.ByteBuffer", NativeByteBuffer(Data(count: count))))
        }
        register("java.nio.ByteBuffer.order(Ljava/nio/ByteOrder;)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                let name = vm.payload(at: vm.handle(args, 1), as: NativeEnum.self)?.name ?? ""
                buffer.littleEndian = name.contains("LITTLE")
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.order()Ljava/nio/ByteOrder;") { vm, args in
            let little = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.littleEndian ?? false
            let name = little ? "LITTLE_ENDIAN" : "BIG_ENDIAN"
            return .object(vm.enumConstant(owner: "java.nio.ByteOrder", names: ["BIG_ENDIAN", "LITTLE_ENDIAN"], wanted: name))
        }
        register("java.nio.ByteBuffer.get()B") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self),
                  buffer.position < buffer.limit
            else { return .int(0) }
            let byte = buffer.readByte(at: buffer.position)
            buffer.position += 1
            return .int(Int32(Int8(bitPattern: byte)))
        }
        register("java.nio.ByteBuffer.get(I)B") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .int(0) }
            return .int(Int32(Int8(bitPattern: buffer.readByte(at: Int(vm.int(args, 1))))))
        }
        register("java.nio.ByteBuffer.get([B)Ljava/nio/ByteBuffer;") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .object(vm.handle(args, 0)) }
            let count = min(buffer.remaining, max(0, self.lengthOfArray(vm, vm.handle(args, 1)) - 0))
            let bytes = Array(buffer.readBytes(at: buffer.position, count: count))
            buffer.position += bytes.count
            self.writeArray(vm, handle: vm.handle(args, 1), at: 0, bytes: bytes)
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.get([BII)Ljava/nio/ByteBuffer;") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .object(vm.handle(args, 0)) }
            let offset = Int(vm.int(args, 2))
            let length = min(Int(vm.int(args, 3)), buffer.remaining)
            let bytes = Array(buffer.readBytes(at: buffer.position, count: max(length, 0)))
            buffer.position += bytes.count
            self.writeArray(vm, handle: vm.handle(args, 1), at: offset, bytes: bytes)
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.getInt()I") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self),
                  buffer.position + 4 <= buffer.limit
            else { return .int(0) }
            let value = Int32(truncatingIfNeeded: buffer.integer(size: 4, at: buffer.position))
            buffer.position += 4
            return .int(value)
        }
        register("java.nio.ByteBuffer.getInt(I)I") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .int(0) }
            return .int(Int32(truncatingIfNeeded: buffer.integer(size: 4, at: Int(vm.int(args, 1)))))
        }
        register("java.nio.ByteBuffer.getShort()S") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self),
                  buffer.position + 2 <= buffer.limit
            else { return .int(0) }
            let value = Int16(truncatingIfNeeded: buffer.integer(size: 2, at: buffer.position))
            buffer.position += 2
            return .int(Int32(value))
        }
        register("java.nio.ByteBuffer.getShort(I)S") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .int(0) }
            return .int(Int32(Int16(truncatingIfNeeded: buffer.integer(size: 2, at: Int(vm.int(args, 1))))))
        }
        register("java.nio.ByteBuffer.getLong()J") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self),
                  buffer.position + 8 <= buffer.limit
            else { return .long(0) }
            let value = buffer.integer(size: 8, at: buffer.position)
            buffer.position += 8
            return .long(value)
        }
        register("java.nio.ByteBuffer.getLong(I)J") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .long(0) }
            return .long(buffer.integer(size: 8, at: Int(vm.int(args, 1))))
        }
        register("java.nio.ByteBuffer.getFloat()F") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .float(0) }
            let bits = UInt32(truncatingIfNeeded: buffer.integer(size: 4, at: buffer.position))
            buffer.position += 4
            return .float(Float(bitPattern: bits))
        }
        register("java.nio.ByteBuffer.getDouble()D") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .double(0) }
            let bits = UInt64(bitPattern: buffer.integer(size: 8, at: buffer.position))
            buffer.position += 8
            return .double(Double(bitPattern: bits))
        }
        register("java.nio.ByteBuffer.put(B)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeByte(UInt8(truncatingIfNeeded: vm.int(args, 1)), at: buffer.position)
                buffer.position += 1
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.put(IB)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeByte(UInt8(truncatingIfNeeded: vm.int(args, 2)), at: Int(vm.int(args, 1)))
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.put([B)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                let source = self.readArray(vm, vm.handle(args, 1))
                buffer.writeBytes(source, at: buffer.position)
                buffer.position += source.count
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.put([BII)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                let source = self.readArray(vm, vm.handle(args, 1))
                let offset = max(Int(vm.int(args, 2)), 0)
                let length = max(Int(vm.int(args, 3)), 0)
                let slice = Array(source.dropFirst(offset).prefix(length))
                buffer.writeBytes(slice, at: buffer.position)
                buffer.position += slice.count
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putShort(S)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(Int64(Int16(truncatingIfNeeded: vm.int(args, 1))), size: 2, at: buffer.position)
                buffer.position += 2
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putInt(I)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(Int64(vm.int(args, 1)), size: 4, at: buffer.position)
                buffer.position += 4
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putInt(II)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(Int64(vm.int(args, 2)), size: 4, at: Int(vm.int(args, 1)))
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putLong(J)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(vm.long(args, 1), size: 8, at: buffer.position)
                buffer.position += 8
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putLong(IJ)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(vm.long(args, 2), size: 8, at: Int(vm.int(args, 1)))
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putFloat(F)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                let bits = vm.float(args, 1).bitPattern
                buffer.writeInteger(Int64(bits), size: 4, at: buffer.position)
                buffer.position += 4
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putDouble(D)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(Int64(bitPattern: vm.double(args, 1).bitPattern), size: 8, at: buffer.position)
                buffer.position += 8
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.putChar(C)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.writeInteger(Int64(UInt16(truncatingIfNeeded: vm.int(args, 1))), size: 2, at: buffer.position)
                buffer.position += 2
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.hasRemaining()Z") { vm, args in
            let remaining = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.remaining ?? 0
            return .int(remaining > 0 ? 1 : 0)
        }
        register("java.nio.ByteBuffer.capacity()I") { vm, args in
            .int(Int32(vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.capacity ?? 0))
        }
        for (name, returnType) in [("limit()I", nil), ("limit(I)Ljava/nio/ByteBuffer;", true), ("limit(I)Ljava/nio/Buffer;", true)] {
            if returnType == nil {
                register("java.nio.ByteBuffer.\(name)") { vm, args in
                    .int(Int32(vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.limit ?? 0))
                }
            } else {
                register("java.nio.ByteBuffer.\(name)") { vm, args in
                    vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.limit = Int(vm.int(args, 1))
                    return .object(vm.handle(args, 0))
                }
            }
        }
        for method in ["rewind", "clear", "flip"] {
            register("java.nio.ByteBuffer.\(method)()Ljava/nio/ByteBuffer;") { vm, args in
                if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                    switch method {
                    case "rewind": buffer.position = 0
                    case "clear": buffer.position = 0; buffer.limitValue = nil
                    default: buffer.limitValue = buffer.position; buffer.position = 0
                    }
                }
                return .object(vm.handle(args, 0))
            }
        }
        register("java.nio.ByteBuffer.slice()Ljava/nio/ByteBuffer;") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .object(0) }
            let slice = NativeByteBuffer(buffer.readBytes(at: buffer.position, count: buffer.remaining))
            slice.littleEndian = buffer.littleEndian
            return .object(vm.allocateForeign("java.nio.ByteBuffer", slice))
        }
        register("java.nio.ByteBuffer.duplicate()Ljava/nio/ByteBuffer;") { vm, args in
            guard let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) else { return .object(0) }
            let copy = NativeByteBuffer(buffer.data)
            copy.position = buffer.position
            copy.limitValue = buffer.limitValue
            copy.littleEndian = buffer.littleEndian
            return .object(vm.allocateForeign("java.nio.ByteBuffer", copy))
        }
        register("java.nio.ByteBuffer.array()[B") { vm, args in
            let data = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.data ?? Data()
            return .object(vm.byteArray(data))
        }
        register("java.nio.ByteBuffer.arrayOffset()I") { _, _ in .int(0) }
        register("java.nio.ByteBuffer.hasArray()Z") { _, _ in .int(1) }
        register("java.nio.ByteBuffer.position()I") { vm, args in
            .int(Int32(vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.position ?? 0))
        }
        register("java.nio.ByteBuffer.position(I)Ljava/nio/Buffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.position = min(max(Int(vm.int(args, 1)), 0), buffer.limit)
            }
            return .object(vm.handle(args, 0))
        }
        register("java.nio.ByteBuffer.position(I)Ljava/nio/ByteBuffer;") { vm, args in
            if let buffer = vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self) {
                buffer.position = min(max(Int(vm.int(args, 1)), 0), buffer.limit)
            }
            return .object(vm.handle(args, 0))
        }
        for owner in ["java.nio.ByteBuffer", "java.nio.Buffer"] {
            register("\(owner).position()I") { vm, args in
                .int(Int32(vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.position ?? 0))
            }
            register("\(owner).remaining()I") { vm, args in
                .int(Int32(vm.payload(at: vm.handle(args, 0), as: NativeByteBuffer.self)?.remaining ?? 0))
            }
        }
    }

    private func readArray(_ vm: VirtualMachine, _ handle: UInt32) -> [UInt8] {
        guard case .array(let array)? = vm.object(at: handle) else { return [] }
        return array.words.map { UInt8(truncatingIfNeeded: $0) }
    }

    private func writeArray(_ vm: VirtualMachine, handle: UInt32, at offset: Int, bytes: [UInt8]) {
        guard case .array(let array)? = vm.object(at: handle) else { return }
        for (index, byte) in bytes.enumerated() {
            let position = offset + index
            guard array.words.indices.contains(position) else { break }
            array.words[position] = UInt32(byte)
        }
    }

    private func lengthOfArray(_ vm: VirtualMachine, _ handle: UInt32) -> Int {
        guard case .array(let array)? = vm.object(at: handle) else { return 0 }
        return array.words.count
    }

    // MARK: - Unsigned arrays, long ranges and destructuring

    private func installKotlinArrayExtras() {
        let ubyte = "kotlin.UByteArray"
        register("\(ubyte).box-impl([B)Lkotlin/UByteArray;") { vm, args in
            .object(vm.allocateForeign(ubyte, NativeUByteArray(vm.handle(args, 0))))
        }
        register("\(ubyte).constructor-impl([B)[B") { vm, args in
            .object(vm.handle(args, 0))
        }
        register("\(ubyte).unbox-impl()[B") { vm, args in
            guard let boxed = vm.payload(at: vm.handle(args, 0), as: NativeUByteArray.self) else { return .object(0) }
            return .object(boxed.array)
        }
        register("\(ubyte).get-w2LRezQ([BI)B") { vm, args in
            guard case .array(let array)? = vm.object(at: vm.handle(args, 0)) else { return .int(0) }
            let index = Int(vm.int(args, 1))
            guard array.words.indices.contains(index) else { return .int(0) }
            return .int(Int32(Int8(truncatingIfNeeded: array.words[index])))
        }
        register("\(ubyte).getSize-impl([B)I") { vm, args in
            if case .array(let array)? = vm.object(at: vm.handle(args, 0)) {
                return .int(Int32(array.words.count))
            }
            return .int(0)
        }
        register("kotlin.collections.unsigned.UArraysKt.sliceArray-c0bezYM([BLkotlin/ranges/IntRange;)[B") { vm, args in
            guard case .array(let array)? = vm.object(at: vm.handle(args, 0)),
                  let range = vm.payload(at: vm.handle(args, 1), as: NativeRange.self)
            else { return .object(vm.handle(args, 0)) }
            let start = min(max(Int(range.first), 0), array.words.count)
            let end = min(max(Int(range.last) + 1, start), array.words.count)
            let words = Array(array.words[start..<end])
            return .object(vm.allocate(.array(HeapArray(typeDescriptor: "[B", words: words))))
        }
        register("kotlin.collections.ArraysKt.getIndices([B)Lkotlin/ranges/IntRange;") { vm, args in
            let count: Int
            if case .array(let array)? = vm.object(at: vm.handle(args, 0)) {
                count = array.words.count
            } else {
                count = 0
            }
            return .object(vm.allocateForeign("kotlin.ranges.IntRange", NativeRange(first: 0, last: Int32(count - 1))))
        }
        register("kotlin.ranges.RangesKt.until(JJ)Lkotlin/ranges/LongRange;") { vm, args in
            let first = vm.long(args, 0)
            let end = vm.long(args, 2)
            return .object(vm.allocateForeign("kotlin.ranges.LongRange", NativeLongRange(first: first, last: end &- 1)))
        }
        register("kotlin.ranges.LongRange.getFirst()J") { vm, args in
            .long(vm.payload(at: vm.handle(args, 0), as: NativeLongRange.self)?.first ?? 0)
        }
        register("kotlin.ranges.LongRange.getLast()J") { vm, args in
            .long(vm.payload(at: vm.handle(args, 0), as: NativeLongRange.self)?.last ?? 0)
        }
        register("kotlin.text.MatchResult$Destructured.toList()Ljava/util/List;") { vm, args in
            guard let destructured = vm.payload(at: vm.handle(args, 0), as: NativeMatchDestructured.self) else {
                return .object(vm.listHandle([]))
            }
            let groups = destructured.result.groups.dropFirst().map { vm.stringHandle($0) }
            return .object(vm.listHandle(groups))
        }
        register("kotlin.jvm.internal.PropertyReference1Impl.<init>(Ljava/lang/Class;Ljava/lang/String;Ljava/lang/String;I)V") { vm, args in
            let handle = vm.handle(args, 0)
            guard handle != 0 else { throw InterpreterError.nullReference("PropertyReference1Impl.<init>") }
            vm.foreign[handle] = NativePropertyRefName(vm.text(args, 2))
            return .void
        }
    }

    // MARK: - Text

    private func installKotlinTextExtrasForNewSources() {
        let strings = "kotlin.text.StringsKt"
        register("\(strings).decodeToString([B)Ljava/lang/String;") { vm, args in
            guard case .array(let array)? = vm.object(at: vm.handle(args, 0)) else {
                return .object(vm.stringHandle(""))
            }
            let data = Data(array.words.map { UInt8(truncatingIfNeeded: $0) })
            return .object(vm.stringHandle(String(decoding: data, as: UTF8.self)))
        }
        register("\(strings).firstOrNull(Ljava/lang/CharSequence;)Ljava/lang/Character;") { vm, args in
            guard let text = vm.string(at: vm.handle(args, 0)), let scalar = text.unicodeScalars.first else {
                return .object(0)
            }
            return .object(vm.allocateForeign("java.lang.Character", NativeBox(scalar.value)))
        }
        register("\(strings).startsWith$default(Ljava/lang/CharSequence;CZILjava/lang/Object;)Z") { vm, args in
            let text = vm.toString(args, 0)
            let prefix = String(UnicodeScalar(vm.handle(args, 1)) ?? " ")
            let ignoreCase = vm.int(args, 2) != 0
            let matches = ignoreCase
                ? text.lowercased().hasPrefix(prefix.lowercased())
                : text.hasPrefix(prefix)
            return .int(matches ? 1 : 0)
        }
        register("\(strings).substring(Ljava/lang/String;Lkotlin/ranges/IntRange;)Ljava/lang/String;") { vm, args in
            let text = vm.text(args, 0)
            guard let range = vm.payload(at: vm.handle(args, 1), as: NativeRange.self) else {
                return .object(vm.stringHandle(text))
            }
            let characters = Array(text)
            let start = min(max(Int(range.first), 0), characters.count)
            let end = min(max(Int(range.last) + 1, start), characters.count)
            return .object(vm.stringHandle(String(characters[start..<end])))
        }
        for (method, before) in [("substringBefore", true), ("substringAfter", false)] {
            register("\(strings).\(method)$default(Ljava/lang/String;CLjava/lang/String;ILjava/lang/Object;)Ljava/lang/String;") { vm, args in
                let source = vm.text(args, 0)
                let delimiter = String(UnicodeScalar(vm.handle(args, 1)) ?? " ")
                let missing = vm.text(args, 2)
                guard !delimiter.isEmpty, let range = source.range(of: delimiter) else {
                    return .object(vm.stringHandle(before ? source : missing))
                }
                let value = before ? String(source[..<range.lowerBound]) : String(source[range.upperBound...])
                return .object(vm.stringHandle(value))
            }
            register("\(strings).\(method)(Ljava/lang/String;C)Ljava/lang/String;") { vm, args in
                let source = vm.text(args, 0)
                let delimiter = String(UnicodeScalar(vm.handle(args, 1)) ?? " ")
                guard !delimiter.isEmpty, let range = source.range(of: delimiter) else {
                    return .object(vm.stringHandle(source))
                }
                let value = before ? String(source[..<range.lowerBound]) : String(source[range.upperBound...])
                return .object(vm.stringHandle(value))
            }
        }
        register("\(strings).substringAfterLast$default(Ljava/lang/String;CLjava/lang/String;ILjava/lang/Object;)Ljava/lang/String;") { vm, args in
            let source = vm.text(args, 0)
            let delimiter = String(UnicodeScalar(vm.handle(args, 1)) ?? " ")
            let missing = vm.text(args, 2)
            guard !delimiter.isEmpty, let range = source.range(of: delimiter, options: .backwards) else {
                return .object(vm.stringHandle(missing))
            }
            return .object(vm.stringHandle(String(source[range.upperBound...])))
        }
    }

    private func toString(_ arguments: [UInt32], _ index: Int) -> String {
        guard let handle = Optional(handle(arguments, index)), handle != 0 else { return "" }
        if let text = string(at: handle) { return text }
        if case .instance? = object(at: handle) {
            if let builder = payload(at: handle, as: NativeStringBuilder.self) { return builder.text }
        }
        if case .array(let array)? = object(at: handle) {
            let data = Data(array.words.map { UInt8(truncatingIfNeeded: $0) })
            return String(decoding: data, as: UTF8.self)
        }
        return stringValue(of: handle)
    }

    // MARK: - Collections

    private func installKotlinCollectionExtrasForNewSources() {
        let list = "Ljava/util/List;"
        let iterable = "Ljava/lang/Iterable;"
        let collection = "Ljava/util/Collection;"
        let map = "Ljava/util/Map;"

        register("kotlin.collections.CollectionsKt.contains(\(iterable)Ljava/lang/Object;)Z") { vm, args in
            let items = try vm.list(args, 0, "contains").items
            let wanted = vm.handle(args, 1)
            let wantedText = vm.string(at: wanted)
            let found = items.contains { item in
                if item == wanted { return true }
                if let a = vm.string(at: item), let b = wantedText { return a == b }
                if let a = vm.payload(at: item, as: NativeBox.self), let b = vm.payload(at: wanted, as: NativeBox.self) {
                    return a.bits == b.bits
                }
                return false
            }
            return .int(found ? 1 : 0)
        }
        register("kotlin.collections.CollectionsKt.random(\(collection)Lkotlin/random/Random;)Ljava/lang/Object;") { vm, args in
            let items = try vm.list(args, 0, "random").items
            guard !items.isEmpty else { throw InterpreterError.javaException("NoSuchElementException: Collection is empty.") }
            return .object(items[Int.random(in: 0..<items.count)])
        }
        register("kotlin.collections.CollectionsKt.toCollection(\(iterable)\(collection))\(collection)") { vm, args in
            let source = try vm.list(args, 0, "toCollection").items
            let target = try vm.list(args, 1, "toCollection")
            for item in source where !target.items.contains(item) { target.items.append(item) }
            return .object(vm.handle(args, 1))
        }
        register("kotlin.collections.CollectionsKt.single(\(list))Ljava/lang/Object;") { vm, args in
            let items = try vm.list(args, 0, "single").items
            guard items.count == 1, let item = items.first else {
                throw InterpreterError.javaException("IllegalArgumentException: List has more than one element.")
            }
            return .object(item)
        }
        register("kotlin.collections.CollectionsKt.singleOrNull(\(list))Ljava/lang/Object;") { vm, args in
            let items = try vm.list(args, 0, "singleOrNull").items
            return .object(items.count == 1 ? items[0] : 0)
        }
        register("kotlin.collections.MapsKt.build(\(map))Ljava/util/Map;") { vm, args in
            .object(vm.handle(args, 0))
        }
        register("kotlin.collections.MapsKt.createMapBuilder()Ljava/util/Map;") { vm, _ in
            .object(vm.allocateForeign("kotlin.collections.MapBuilder", NativeMap()))
        }
        register("kotlin.collections.MapsKt.plus(\(map)Lkotlin/Pair;)Ljava/util/Map;") { vm, args in
            let source = try vm.map(args, 0, "MapsKt.plus")
            let copy = NativeMap()
            copy.entries = source.entries
            copy.keyHandles = source.keyHandles
            if let pair = vm.payload(at: vm.handle(args, 1), as: NativePair.self) {
                vm.setMapEntry(copy, key: pair.first, value: pair.second)
            }
            return .object(vm.allocateForeign("java.util.LinkedHashMap", copy))
        }
    }

    // MARK: - Timing and coroutines

    private func installTimingExtras() {
        let unit = "Lkotlin/time/DurationUnit;"
        register("kotlin.time.DurationKt.toDuration(J\(unit))J") { vm, args in
            let value = vm.long(args, 0)
            let name = vm.payload(at: vm.handle(args, 2), as: NativeEnum.self)?.name ?? "NANOSECONDS"
            return .long(Self.durationNanoseconds(value, unit: name))
        }
        register("kotlin.time.DurationKt.toDuration(I\(unit))J") { vm, args in
            let value = Int64(vm.int(args, 0))
            let name = vm.payload(at: vm.handle(args, 1), as: NativeEnum.self)?.name ?? "NANOSECONDS"
            return .long(Self.durationNanoseconds(value, unit: name))
        }
        register("kotlinx.coroutines.DelayKt.delay-VtjQ1oo(JLkotlin/coroutines/Continuation;)Ljava/lang/Object;") { vm, args in
            .object(vm.allocateForeign("kotlin.Unit", NSNull()))
        }
        register("kotlinx.coroutines.Dispatchers.getIO()Lkotlinx/coroutines/CoroutineDispatcher;") { vm, _ in
            .object(vm.runtimeInstance("kotlinx.coroutines.CoroutineDispatcher"))
        }
        // A rate limiter waits on a condition with the time it has left: let the clock move
        // on, so the next pass of its loop finds the window open.
        register("java.util.concurrent.locks.Condition.awaitNanos(J)J") { vm, args in
            let nanoseconds = vm.long(args, 1)
            let seconds = min(max(Double(nanoseconds) / 1_000_000_000, 0), 2)
            if seconds > 0.001 {
                Thread.sleep(forTimeInterval: seconds)
            }
            return .long(0)
        }
    }

    private static func durationNanoseconds(_ value: Int64, unit: String) -> Int64 {
        switch unit.uppercased() {
        case "NANOSECONDS": return value
        case "MICROSECONDS": return value &* 1_000
        case "MILLISECONDS": return value &* 1_000_000
        case "SECONDS": return value &* 1_000_000_000
        case "MINUTES": return value &* 60_000_000_000
        case "HOURS": return value &* 3_600_000_000_000
        case "DAYS": return value &* 86_400_000_000_000
        default: return value
        }
    }

    // MARK: - Reflection and headers

    private func installClassForNameCheck() {
        register("java.lang.Class.forName(Ljava/lang/String;)Ljava/lang/Class;") { vm, args in
            let name = vm.text(args, 0)
            let known = vm.hasDexClass(name)
                || Self.librarySupertypes[name] != nil
                || ["java.", "javax.", "kotlin.", "kotlinx.", "android.", "androidx.", "okhttp3.", "okio.", "org.jsoup."]
                    .contains(where: { name.hasPrefix($0) })
            guard known else {
                throw InterpreterError.javaException("ClassNotFoundException: \(name)")
            }
            return .object(vm.classHandle(name))
        }
    }

    /// The headers a source sends are the ones its own builder makes: KeiSource adds the
    /// Referer and browser headers there, and the older stand-in returned only the agent.
    private func installHeadersFromBuilder() {
        register("eu.kanade.tachiyomi.source.online.HttpSource.getHeaders()Lokhttp3/Headers;") { vm, args in
            let source = vm.handle(args, 0)
            if let builder = try? vm.call(
                method: "headersBuilder",
                descriptor: "()Lokhttp3/Headers$Builder;",
                on: source
            ), case .object(let builderHandle) = builder.value,
               builderHandle != 0,
               let built = try? vm.call(
                   method: "build",
                   descriptor: "()Lokhttp3/Headers;",
                   on: builderHandle
               ), case .object(let headers) = built.value, headers != 0 {
                return .object(headers)
            }
            let headers = NativeHeaders()
            headers.entries.append(("User-Agent", browserUserAgent))
            return .object(vm.allocateForeign("okhttp3.Headers", headers))
        }
    }
}
