import CoreGraphics

/// All shapes, ordered by group; later picture selection offers them per group.
enum PictureCatalog {
    static let all: [Picture] = [
        RunningShoePictures.all, CarbonShoePictures.all, OtherShoePictures.all, BikePictures.all, WheelPictures.all,
        BottomBracketPictures.all, DrivetrainPictures.all, BrakePictures.all, TirePictures.all,
        CockpitPictures.all, SaddlePictures.all, ContactPictures.all,
    ].flatMap { $0 }

    static func picture(_ id: String) -> Picture? { all.first { $0.id == id } }
}

extension Picture {
    /// German display name from the String Catalog.
    var name: String { DisplayNames.string("picture.\(id)") }
}

extension PictureGroup {
    var name: String { DisplayNames.string("pictureGroup.\(rawValue)") }
}

extension PictureRenderer {
    static func image(_ request: PictureRequest) -> CGImage? {
        PictureCatalog.picture(request.id).flatMap { image(request, of: $0) }
    }
}
