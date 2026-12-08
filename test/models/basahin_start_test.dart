import 'package:alalay/models/basahin_start.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fakes.dart';

void main() {
  test('modes: camera, for Lai (camera or gallery), show a document', () {
    expect(const BasahinStart.camera().forLai, isFalse);
    expect(const BasahinStart.forLai().mode, BasahinStartMode.laiCamera);
    expect(
      const BasahinStart.forLai(gallery: true).mode,
      BasahinStartMode.laiGallery,
    );
    expect(const BasahinStart.forLai(gallery: true).forLai, isTrue);
    final doc = docOf(['MERALCO']);
    final show = BasahinStart.show(doc);
    expect(show.forLai, isFalse);
    expect(show.document, same(doc));
    show.validate();
    expect(
      show.copyWith(mode: BasahinStartMode.camera).mode,
      BasahinStartMode.camera,
    );
  });

  test('showing needs a document with text', () {
    expect(
      () => BasahinStart.show(docOf([])).validate(),
      throwsA(isA<ValidationException>()),
    );
  });
}
