import 'package:find_it/screens/publish_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('es');
  });

  testWidgets('Publicar sin datos muestra los errores del formulario', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    // Con el formulario vacío la validación falla antes de tocar Firebase.
    await tester.pumpWidget(const MaterialApp(home: PublishScreen()));

    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Publicar reporte'), 200, scrollable: list);
    await tester.tap(find.text('Publicar reporte'));
    await tester.pump(const Duration(milliseconds: 300));

    final errors = find
        .byWidgetPredicate((w) => w is FormField, skipOffstage: false)
        .evaluate()
        .map((e) => ((e as StatefulElement).state as FormFieldState).errorText)
        .whereType<String>()
        .toList();
    expect(errors, containsAll(['Escribe un nombre (mín. 3 letras)', 'Describe el objeto (mín. 10 caracteres)']));
    expect(find.text('Toca para marcarlo en el mapa'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Agrega al menos una foto'), -200, scrollable: list);
    expect(find.text('Agrega al menos una foto'), findsOneWidget);
  });
}
