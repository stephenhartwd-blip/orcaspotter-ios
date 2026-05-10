import Foundation
import CoreLocation
import UIKit

struct Whale: Identifiable, Codable, Equatable {
    let id: String
    let name: String
    let species: String
    let info: String
    let date: String           // "yyyy-MM-dd"
    let latitude: Double
    let longitude: Double
    let area: String?
    let source: String?
    let behaviors: [String]

    // ✅ NEW: optional photo fields from iNaturalist / API
    let photoURL: String?
    let photoLicense: String?
    let photoAttribution: String?

    // Individual whale tracking
    let individualId: String?
    let individualName: String?

    let seasonalStatus: String?
    let notable: Bool?

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }

    var sourceURL: URL? {
        guard let source, let url = URL(string: source) else { return nil }
        return url
    }

    var photoImageURL: URL? {
        guard let s = photoURL, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let url = URL(string: s) else { return nil }
        return url
    }

    var hasPhoto: Bool { photoImageURL != nil }

    // MARK: - Species helpers

    var isBlueWhale: Bool  { species.lowercased().contains("blue whale") }
    var isSpermWhale: Bool { species.lowercased().contains("sperm") }
    var isOrca: Bool       { species.lowercased().contains("orca") }
    var isHumpback: Bool   { species.lowercased().contains("humpback") }
    var isGrayWhale: Bool  {
        let s = species.lowercased()
        return s.contains("gray whale") || s.contains("grey whale")
    }
    var isFinWhale: Bool   { species.lowercased().contains("fin whale") }

    // MARK: - Pin image & tags

    var pinImageCandidates: [String] {
        if isBlueWhale {
            return ["bluewhale1"]
        } else if isSpermWhale {
            return ["sperm1pin"]
        } else if isOrca {
            return ["OrcaPin"]
        } else if isHumpback {
            return ["humpbackwhalepin"]
        } else if isGrayWhale {
            return ["greywhalepin"]
        } else if isFinWhale {
            return ["defaultpin"]
        } else {
            return ["defaultpin"]
        }
    }

    var pinImageName: String {
        for name in pinImageCandidates {
            if UIImage(named: name) != nil { return name }
        }
        return "defaultpin"
    }

    var tagText: String {
        if isBlueWhale  { return "Blue Whale" }
        if isSpermWhale { return "Sperm Whale" }
        if isOrca       { return "Orca" }
        if isHumpback   { return "Humpback" }
        if isGrayWhale  { return "Gray Whale" }
        if isFinWhale   { return "Fin Whale" }
        return species
    }

    var tagColorKey: String {
        if isBlueWhale             { return "purple" }
        if isSpermWhale            { return "gray" }
        if isOrca                  { return "purple" }
        if isHumpback              { return "blue" }
        if isGrayWhale             { return "gray" }
        if isFinWhale              { return "blue" }
        return "gray"
    }

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id, name, species, info, date, latitude, longitude
        case area, source, behaviors
        case photoURL, photoLicense, photoAttribution
        case individualId, individualName
        case seasonalStatus, notable
    }

    init(
        id: String, name: String, species: String, info: String, date: String,
        latitude: Double, longitude: Double, area: String?, source: String?,
        behaviors: [String],
        photoURL: String? = nil,
        photoLicense: String? = nil,
        photoAttribution: String? = nil,
        individualId: String? = nil,
        individualName: String? = nil,
        seasonalStatus: String? = nil,
        notable: Bool? = nil
    ) {
        self.id = id
        self.name = name
        self.species = species
        self.info = info
        self.date = date
        self.latitude = latitude
        self.longitude = longitude
        self.area = area
        self.source = source
        self.behaviors = behaviors
        self.photoURL = photoURL
        self.photoLicense = photoLicense
        self.photoAttribution = photoAttribution
        self.individualId = individualId
        self.individualName = individualName
        self.seasonalStatus = seasonalStatus
        self.notable = notable
    }

    // ✅ Safe decoding — older JSON without photo fields still works
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id       = try c.decode(String.self, forKey: .id)
        name     = try c.decode(String.self, forKey: .name)
        species  = try c.decode(String.self, forKey: .species)
        info     = try c.decode(String.self, forKey: .info)
        date     = try c.decode(String.self, forKey: .date)
        latitude = try c.decode(Double.self, forKey: .latitude)
        longitude = try c.decode(Double.self, forKey: .longitude)
        area     = try c.decodeIfPresent(String.self, forKey: .area)
        source   = try c.decodeIfPresent(String.self, forKey: .source)
        behaviors = try c.decodeIfPresent([String].self, forKey: .behaviors) ?? []

        // ✅ All three photo fields are optional — nil if absent in JSON
        photoURL           = try c.decodeIfPresent(String.self, forKey: .photoURL)
        photoLicense       = try c.decodeIfPresent(String.self, forKey: .photoLicense)
        photoAttribution   = try c.decodeIfPresent(String.self, forKey: .photoAttribution)

        individualId       = try c.decodeIfPresent(String.self, forKey: .individualId)
        individualName     = try c.decodeIfPresent(String.self, forKey: .individualName)
        seasonalStatus     = try c.decodeIfPresent(String.self, forKey: .seasonalStatus)
        notable            = try c.decodeIfPresent(Bool.self,   forKey: .notable)
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id,        forKey: .id)
        try c.encode(name,      forKey: .name)
        try c.encode(species,   forKey: .species)
        try c.encode(info,      forKey: .info)
        try c.encode(date,      forKey: .date)
        try c.encode(latitude,  forKey: .latitude)
        try c.encode(longitude, forKey: .longitude)
        try c.encodeIfPresent(area,   forKey: .area)
        try c.encodeIfPresent(source, forKey: .source)
        try c.encode(behaviors, forKey: .behaviors)
        try c.encodeIfPresent(photoURL,         forKey: .photoURL)
        try c.encodeIfPresent(photoLicense,     forKey: .photoLicense)
        try c.encodeIfPresent(photoAttribution, forKey: .photoAttribution)
        try c.encodeIfPresent(individualId,     forKey: .individualId)
        try c.encodeIfPresent(individualName,   forKey: .individualName)
        try c.encodeIfPresent(seasonalStatus,   forKey: .seasonalStatus)
        try c.encodeIfPresent(notable,          forKey: .notable)
    }
}
