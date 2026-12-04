// T59: detailed permissions of a person a collection is shared with.
import 'package:brainy/brainy_theme.dart';
import 'package:brainy/collaborators_screen.dart';
import 'package:brainy/collection_permissions.dart';
import 'package:brainy/collections_api.dart';
import 'package:brainy/member_access_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Widget child, {bool dark = false, double width = 390}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    theme: dark ? BrainyTheme.dark : BrainyTheme.light,
    locale: const Locale('fr'),
    supportedLocales: const [Locale('en'), Locale('fr')],
    localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
    home: Scaffold(body: Padding(padding: const EdgeInsets.all(16), child: child)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('older read-and-write members keep the entry permissions', () {
    expect(memberPermissions(BrainyCollectionRole.reader, const []), isEmpty);
    expect(memberPermissions(BrainyCollectionRole.editor, const []), entryPermissions);
    expect(memberPermissions(BrainyCollectionRole.editor, const [deleteFormats, addEntries]), [addEntries, deleteFormats]);
    expect(memberPermissions(BrainyCollectionRole.owner, const []), allPermissions);
  });

  test('presets and sentences', () {
    expect(presetOf(const []), AccessPreset.reader);
    expect(presetOf(const [deleteEntries, addEntries, editEntries]), AccessPreset.entries);
    expect(presetOf(allPermissions), AccessPreset.all);
    expect(presetOf(const [addEntries, editFormats]), AccessPreset.custom);
    expect(describePermissions(const [addEntries, editFormats, deleteFormats], true), 'Vous pouvez ajouter des entrées ; modifier et supprimer des formats de données. Le nom de la collection et le partage restent gérés par le propriétaire.');
    expect(describePermissions(entryPermissions, false), 'You can add, modify and delete entries. The owner keeps managing the structure.');
  });

  for (final dark in [false, true]) {
    testWidgets('custom access shows one box per action (dark=$dark)', (tester) async {
      List<String>? chosen = const [addEntries];
      await _pump(tester, StatefulBuilder(builder: (context, setState) => MemberAccessPicker(
        permissions: chosen, personName: 'Kevin', french: true, allowNone: true,
        onChanged: (value) => setState(() => chosen = value),
      )), dark: dark);
      expect(find.text('Personnalisé…'), findsOneWidget);
      expect(find.text('Entrées'), findsOneWidget);
      expect(find.text('Formats de données'), findsOneWidget);
      expect(find.byType(Checkbox), findsNWidgets(6));
      await tester.tap(find.text('Modifier').last);
      await tester.pumpAndSettle();
      expect(chosen, [addEntries, editFormats]);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a preset replaces the permissions at once', (tester) async {
    List<String>? chosen = const [];
    await _pump(tester, StatefulBuilder(builder: (context, setState) => MemberAccessPicker(
      permissions: chosen, personName: 'Kevin', french: true, allowNone: true,
      onChanged: (value) => setState(() => chosen = value),
    )));
    expect(find.text('Lecture seule'), findsOneWidget);
    await tester.tap(find.text('Lecture seule'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrées et formats de données').last);
    await tester.pumpAndSettle();
    expect(chosen, allPermissions);
    expect(find.byType(Checkbox), findsNothing);
  });

  testWidgets('the banner names the custom access', (tester) async {
    await _pump(tester, const SharedCollectionBanner(ownerName: 'Jacky', permissions: [addEntries, editFormats]), width: 320);
    expect(find.text('Personnalisé'), findsOneWidget);
    expect(find.textContaining('ajouter des entrées ; modifier des formats de données'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
