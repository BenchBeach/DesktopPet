import CryptoKit
import Foundation

// Verify release artifacts with the public key shipped inside MyCat.
func verify(info: URL, feed: URL, archive: URL, downloadURL: String) throws {
    let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: info), format: nil)
    guard let settings = plist as? [String: Any],
          let encodedKey = settings["SUPublicEDKey"] as? String,
          let keyBytes = Data(base64Encoded: encodedKey) else { throw Failure("Missing update public key") }
    let key = try Curve25519.Signing.PublicKey(rawRepresentation: keyBytes)
    let bytes = try Data(contentsOf: feed)
    let marker = Data("<!-- sparkle-signatures:\n".utf8)
    guard let trailer = bytes.range(of: marker, options: .backwards) else { throw Failure("Unsigned appcast") }
    let signedXML = bytes.prefix(upTo: trailer.lowerBound)
    let lines = String(decoding: bytes[trailer.upperBound...], as: UTF8.self).split(separator: "\n")
    let prefix = "edSignature: "
    guard lines.count == 3, lines[0].hasPrefix(prefix), lines[1] == "length: \(signedXML.count)", lines[2] == "-->",
          let signature = Data(base64Encoded: String(lines[0].dropFirst(prefix.count))),
          key.isValidSignature(signature, for: signedXML) else { throw Failure("Invalid appcast signature") }

    let document = try XMLDocument(data: signedXML)
    let items = try document.nodes(forXPath: "/rss/channel/item")
    guard items.count == 1, let item = items.first as? XMLElement,
          let enclosure = item.elements(forName: "enclosure").first,
          enclosure.attribute(forName: "url")?.stringValue == downloadURL,
          item.elements(forName: "sparkle:version").first?.stringValue == settings["CFBundleVersion"] as? String,
          item.elements(forName: "sparkle:shortVersionString").first?.stringValue == settings["CFBundleShortVersionString"] as? String,
          let stamp = enclosure.attribute(forName: "sparkle:edSignature")?.stringValue,
          let archiveSignature = Data(base64Encoded: stamp) else { throw Failure("Appcast does not match this release") }
    let zip = try Data(contentsOf: archive, options: .mappedIfSafe)
    guard enclosure.attribute(forName: "length")?.stringValue == String(zip.count),
          key.isValidSignature(archiveSignature, for: zip) else { throw Failure("Invalid archive length or signature") }
}

struct Failure: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

do {
    let args = CommandLine.arguments
    guard args.count == 5 else { throw Failure("Expected Info.plist, appcast, archive and download URL") }
    try verify(info: URL(fileURLWithPath: args[1]), feed: URL(fileURLWithPath: args[2]),
               archive: URL(fileURLWithPath: args[3]), downloadURL: args[4])
    print("Verified appcast and archive with the bundled public key.")
} catch {
    FileHandle.standardError.write(Data("Update verification failed: \(error)\n".utf8))
    exit(1)
}
