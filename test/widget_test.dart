
import 'package:flutter_test/flutter_test.dart';
import 'package:kopi_nusantara/main.dart';

void main() {
  testWidgets('Kopi Nusantara app smoke test',
          (WidgetTester tester) async {
        await tester.pumpWidget(const KopiNusantaraApp());

        // Menjalankan proses inisialisasi AuthProvider.
        await tester.pumpAndSettle();

        // Memastikan aplikasi berhasil ditampilkan.
        expect(find.byType(KopiNusantaraApp), findsOneWidget);
      });
}
