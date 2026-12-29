import Foundation

/// Minimal read-only LevelDB reader for the original Arc `Local Storage` folder.
///
/// Only what the boost recovery needs: SSTable `.ldb` files (footer → index → data blocks)
/// and `.log` write batches. Blocks may be Snappy-compressed; the decompressor below is
/// bounded and never reads past the block. Unknown or broken structures are skipped.
public enum ArcLevelDBReader {
    static let magic: UInt64 = 0xdb47_7524_8b80_fb57
    public static let maxFile = 64 * 1024 * 1024
    static let maxBlock = 16 * 1024 * 1024

    /// Stored pairs from every table and log file in the directory.
    public static func pairs(in directory: URL, limit: Int = maxFile) -> [(key: Data, value: Data)] {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: directory.path) else {
            return []
        }
        var result: [(key: Data, value: Data)] = []
        var budget = limit
        for name in names.sorted() where budget > 0 && (name.hasSuffix(".ldb") || name.hasSuffix(".log")) {
            let file = directory.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: file, options: .mappedIfSafe), !data.isEmpty else {
                continue
            }
            budget -= data.count
            result.append(contentsOf: name.hasSuffix(".ldb") ? tableEntries(data) : logPairs(data))
        }
        return result
    }

    /// All stored values from every table and log file in the directory.
    public static func values(in directory: URL, limit: Int = maxFile) -> [Data] {
        pairs(in: directory, limit: limit).map(\.value)
    }

    // MARK: varint

    static func varint(_ data: Data, _ offset: inout Int) -> UInt64? {
        var value: UInt64 = 0
        var shift: UInt64 = 0
        while offset < data.count, shift < 64 {
            let byte = data[offset]
            offset += 1
            value |= UInt64(byte & 0x7f) << shift
            if byte & 0x80 == 0 { return value }
            shift += 7
        }
        return nil
    }

    // MARK: table

    static func tableValues(_ data: Data) -> [Data] {
        tableEntries(data).map { $0.value }
    }

    static func tableEntries(_ data: Data) -> [(key: Data, value: Data)] {
        guard data.count > 48 else { return [] }
        // The magic value is always the last 8 bytes; the footer sits in the 48 before it
        // and holds the metaindex handle, then the index handle, then padding.
        var magicValue: UInt64 = 0
        for i in (data.count - 8..<data.count).reversed() { magicValue = (magicValue << 8) | UInt64(data[i]) }
        guard magicValue == magic else { return [] }
        var cursor = data.count - 48
        guard varint(data, &cursor) != nil, varint(data, &cursor) != nil,
            let indexOffset = varint(data, &cursor), let indexSize = varint(data, &cursor),
            let index = block(data, offset: Int(indexOffset), size: Int(indexSize))
        else { return [] }

        // Each index entry is key → (block offset, block size).
        var handles: [(Int, Int)] = []
        var offset = 0
        let end = entriesEnd(index)
        while offset < end {
            guard let shared = varint(index, &offset), let nonShared = varint(index, &offset),
                let valueLength = varint(index, &offset), shared <= UInt64(Int.max),
                offset + Int(nonShared) + Int(valueLength) <= index.count
            else { break }
            offset += Int(nonShared)
            let handle = Data(index[offset..<(offset + Int(valueLength))])
            offset += Int(valueLength)
            var handleCursor = 0
            guard let blockOffset = varint(handle, &handleCursor),
                let blockSize = varint(handle, &handleCursor)
            else { continue }
            handles.append((Int(blockOffset), Int(blockSize)))
        }
        var result: [(key: Data, value: Data)] = []
        for (blockOffset, blockSize) in handles {
            guard let content = block(data, offset: blockOffset, size: blockSize) else { continue }
            result.append(contentsOf: entries(content))
        }
        return result
    }

    /// Block entries: shared-prefix length, new key bytes, value length, key tail, value.
    static func entries(_ block: Data) -> [(key: Data, value: Data)] {
        var result: [(key: Data, value: Data)] = []
        var offset = 0
        var previous = Data()
        let end = max(1, entriesEnd(block))
        while offset < end {
            guard let shared = varint(block, &offset), let nonShared = varint(block, &offset),
                let valueLength = varint(block, &offset),
                offset + Int(nonShared) + Int(valueLength) <= end
            else { break }
            // The first entry shares bytes with the last key of the previous block.
            var key = Data(previous.prefix(min(Int(shared), previous.count)))
            key.append(Data(block[offset..<(offset + Int(nonShared))]))
            offset += Int(nonShared)
            result.append((key: key, value: Data(block[offset..<(offset + Int(valueLength))])))
            offset += Int(valueLength)
            previous = key
        }
        return result
    }

    /// The handle size covers the payload only; a codec byte and 4-byte CRC follow it.
    static func block(_ data: Data, offset: Int, size: Int) -> Data? {
        guard size > 0, size <= maxBlock, offset >= 0, offset + size + 5 <= data.count else { return nil }
        let body = Data(data[offset..<(offset + size)])
        switch data[offset + size] {
        case 0: return body
        case 1: return snappy(body)
        default: return nil
        }
    }

    /// Restart tables in Arc's tables do not carry a readable count at the block end,
    /// so the entry region is found by walking entries until the first record that overruns.
    static func entriesEnd(_ block: Data) -> Int {
        var offset = 0
        while offset < block.count {
            let start = offset
            guard let shared = varint(block, &offset), let nonShared = varint(block, &offset),
                let valueLength = varint(block, &offset),
                offset + Int(nonShared) + Int(valueLength) <= block.count
            else { return start }
            offset += Int(nonShared) + Int(valueLength)
        }
        return offset
    }

    // MARK: log

    static func logValues(_ data: Data) -> [Data] {
        logPairs(data).map(\.value)
    }

    static func logPairs(_ data: Data) -> [(key: Data, value: Data)] {
        var result: [(key: Data, value: Data)] = []
        var pieces = Data()
        var offset = 0
        while offset + 7 <= data.count {
            let length = Int(data[offset + 4]) | (Int(data[offset + 5]) << 8)
            let type = data[offset + 6]
            offset += 7
            guard offset + length <= data.count else { break }
            let payload = Data(data[offset..<(offset + length)])
            offset += length
            switch type {
            case 1, 2:
                pieces = payload
                if type == 2 { continue }
            case 3, 4:
                pieces.append(payload)
                if type == 3 { continue }
            default:
                pieces = Data()
                continue
            }
            result.append(contentsOf: batchPairs(pieces))
            pieces = Data()
        }
        return result
    }

    static func batch(_ payload: Data) -> [Data] {
        batchPairs(payload).map(\.value)
    }

    static func batchPairs(_ payload: Data) -> [(key: Data, value: Data)] {
        var offset = 12  // sequence number (8) + count (4)
        guard payload.count >= offset else { return [] }
        var result: [(key: Data, value: Data)] = []
        while offset < payload.count {
            let tag = payload[offset]
            offset += 1
            guard let keyLength = varint(payload, &offset), offset + Int(keyLength) <= payload.count
            else { break }
            let key = Data(payload[offset..<(offset + Int(keyLength))])
            offset += Int(keyLength)
            guard let valueLength = varint(payload, &offset), offset + Int(valueLength) <= payload.count
            else { break }
            // Tag 0 is a DELETE that leaves no value behind.
            if tag == 1 {
                result.append((key: key, value: Data(payload[offset..<(offset + Int(valueLength))])))
            }
            offset += Int(valueLength)
        }
        return result
    }

    // MARK: snappy

    /// Snappy block format: varint decoded length, then literal/copy tags.
    static func snappy(_ input: Data) -> Data? {
        var offset = 0
        guard let declared = varint(input, &offset), declared <= UInt64(maxBlock) else { return nil }
        let expected = Int(declared)
        var output = Data()
        output.reserveCapacity(expected)
        while offset < input.count {
            let tag = input[offset]
            offset += 1
            switch tag & 0x03 {
            case 0:
                let length: Int
                let code = Int(tag >> 2)
                if code < 60 {
                    length = code + 1
                } else {
                    // Lengths 61+ use 1-4 little-endian bytes holding `length - 1`.
                    let bytes = code - 59
                    guard (1...4).contains(bytes), offset + bytes <= input.count else { return nil }
                    var encoded = 0
                    for i in 0..<bytes { encoded |= Int(input[offset + i]) << (8 * i) }
                    offset += bytes
                    length = encoded + 1
                }
                guard offset + length <= input.count else { return nil }
                output.append(input[offset..<(offset + length)])
                offset += length
            case 1:
                guard offset < input.count else { return nil }
                let length = 4 + Int((tag >> 2) & 0x07)
                let distance = (Int(tag >> 5) << 8 | Int(input[offset]))
                offset += 1
                guard appendCopy(&output, length: length, distance: distance, expected: expected)
                else { return nil }
            case 2:
                guard offset + 2 <= input.count else { return nil }
                let length = 1 + Int(tag >> 2)
                let distance = Int(input[offset]) | (Int(input[offset + 1]) << 8)
                offset += 2
                guard appendCopy(&output, length: length, distance: distance, expected: expected)
                else { return nil }
            default:
                guard offset + 4 <= input.count else { return nil }
                let length = 1 + Int(tag >> 2)
                let distance =
                    Int(input[offset]) | (Int(input[offset + 1]) << 8)
                    | (Int(input[offset + 2]) << 16) | (Int(input[offset + 3]) << 24)
                offset += 4
                guard appendCopy(&output, length: length, distance: distance, expected: expected)
                else { return nil }
            }
            if output.count > expected { return nil }
        }
        // Be lenient: a truncated tail is still usable for a bounded value scan.
        return output.isEmpty ? nil : output
    }

    static func appendCopy(_ output: inout Data, length: Int, distance: Int, expected: Int) -> Bool {
        guard distance > 0, distance <= output.count, output.count + length <= expected else { return false }
        var source = output.count - distance
        for _ in 0..<length {
            output.append(output[output.startIndex + source])
            source += 1
        }
        return true
    }
}
