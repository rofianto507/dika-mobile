import 'package:dikamobile/shared/widgets/password_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)));

bool _tersembunyi(WidgetTester t) => t.widget<EditableText>(find.byType(EditableText)).obscureText;

void main() {
  testWidgets('ikon mata menampilkan lalu menyembunyikan password', (t) async {
    final c = TextEditingController(text: 'RahasiaUji123');
    await t.pumpWidget(_app(PasswordField(controller: c)));

    expect(_tersembunyi(t), isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.byTooltip('Tampilkan password'), findsOneWidget);

    await t.tap(find.byIcon(Icons.visibility_outlined));
    await t.pump();
    expect(_tersembunyi(t), isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    expect(find.byTooltip('Sembunyikan password'), findsOneWidget);
    expect(c.text, 'RahasiaUji123'); // isi tidak berubah

    await t.tap(find.byIcon(Icons.visibility_off_outlined));
    await t.pump();
    expect(_tersembunyi(t), isTrue);
  });

  testWidgets('tiga kolom ganti password masing-masing punya ikon mata sendiri', (t) async {
    final a = TextEditingController(), b = TextEditingController(), d = TextEditingController();
    await t.pumpWidget(_app(Column(children: [
      PasswordField(controller: a, label: 'Password lama'),
      PasswordField(controller: b, label: 'Password baru'),
      PasswordField(controller: d, label: 'Ulangi password baru'),
    ])));
    expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(3));

    // membuka satu kolom tidak membuka kolom lain
    await t.tap(find.byIcon(Icons.visibility_outlined).at(1));
    await t.pump();
    final status = t.widgetList<EditableText>(find.byType(EditableText)).map((e) => e.obscureText).toList();
    expect(status, [true, false, true]);
  });

  testWidgets('validator dan label tetap berfungsi', (t) async {
    final key = GlobalKey<FormState>();
    await t.pumpWidget(_app(Form(
      key: key,
      child: PasswordField(controller: TextEditingController(), label: 'Password baru', helperText: 'Minimal 8 karakter', validator: (v) => (v ?? '').length < 8 ? 'Minimal 8 karakter' : null),
    )));
    expect(find.text('Password baru'), findsOneWidget);
    expect(key.currentState!.validate(), isFalse);
    await t.pump();
    expect(find.text('Minimal 8 karakter'), findsWidgets);
  });
}
