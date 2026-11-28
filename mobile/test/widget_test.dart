import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/main.dart';

void main() {
  testWidgets('abre a tela de login da Crisântemos SST', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Crisântemos SST'), findsOneWidget);
    expect(find.text('E-mail'), findsOneWidget);
    expect(find.text('Senha'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
