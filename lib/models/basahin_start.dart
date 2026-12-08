import 'scanned_document.dart';
import 'validation_exception.dart';

/// How the Basahin screen opens (its route argument).
enum BasahinStartMode {
  /// The normal camera: read the photo aloud here.
  camera,

  /// The camera for Lai: the text goes back to the chat, not read here.
  laiCamera,

  /// The gallery picker for Lai: same, from a saved photo or screenshot.
  laiGallery,

  /// A document Lai already has, shown with Basahin's reading tools.
  show,
}

/// The route argument for `/basahin`. Not stored: it only says how the
/// screen starts, so it has no map form.
class BasahinStart {
  const BasahinStart.camera() : mode = BasahinStartMode.camera, document = null;

  /// The + button on the Lai page: take a photo, or pick one ([gallery]).
  const BasahinStart.forLai({bool gallery = false})
    : mode = gallery ? BasahinStartMode.laiGallery : BasahinStartMode.laiCamera,
      document = null;

  /// "Buksan sa Basahin" on a photo Lai has read.
  const BasahinStart.show(ScannedDocument this.document)
    : mode = BasahinStartMode.show;

  final BasahinStartMode mode;
  final ScannedDocument? document;

  /// Whether the read text goes back to Lai instead of being read here.
  bool get forLai =>
      mode == BasahinStartMode.laiCamera || mode == BasahinStartMode.laiGallery;

  void validate() {
    if (mode == BasahinStartMode.show && (document?.isEmpty ?? true)) {
      throw const ValidationException(
        'document',
        'Basahin needs a document to show',
      );
    }
  }

  BasahinStart copyWith({BasahinStartMode? mode, ScannedDocument? document}) {
    final m = mode ?? this.mode;
    return switch (m) {
      BasahinStartMode.camera => const BasahinStart.camera(),
      BasahinStartMode.laiCamera => const BasahinStart.forLai(),
      BasahinStartMode.laiGallery => const BasahinStart.forLai(gallery: true),
      BasahinStartMode.show => BasahinStart.show(document ?? this.document!),
    };
  }
}
