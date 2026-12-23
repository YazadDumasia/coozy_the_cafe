import 'dart:convert';
import 'dart:typed_data';

import 'package:coozy_the_cafe/packages/checkout/checkout.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:coozy_the_cafe/packages/database/coozy_database.dart';
import 'package:coozy_the_cafe/packages/database/src/utils/database_backup_crypto.dart';
import 'package:coozy_the_cafe/packages/reports/presentation/services/report_export_service.dart';
import 'package:coozy_the_cafe/packages/settings/data/datasources/currency_exchange_api_service.dart';
import 'package:coozy_the_cafe/packages/settings/domain/services/esc_pos_ticket_builder.dart';
import 'package:coozy_the_cafe/packages/settings/domain/services/local_p2p_sync_service.dart';
import 'package:coozy_the_cafe/packages/settings/domain/services/thermal_printer_service.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  group('DatabaseBackupCrypto (AES-256-GCM)', () {
    test('roundtrips plaintext, detects bit-flip tampering, and validates SQLite header', () async {
      final memoryKeys = <String, String>{};
      final crypto = DatabaseBackupCrypto(
        readKey: (key) async => memoryKeys[key],
        writeKey: (key, val) async => memoryKeys[key] = val,
      );

      final sqliteHeader = Uint8List.fromList([
        ...utf8.encode('SQLite format 3\x00'),
        1,
        2,
        3,
        4,
        5,
        6,
      ]);
      expect(DatabaseBackupCrypto.hasValidSqliteHeader(sqliteHeader), isTrue);
      expect(
        DatabaseBackupCrypto.hasValidSqliteHeader(utf8.encode('{"bad":true}')),
        isFalse,
      );

      final ciphertext = await crypto.encryptBytes(sqliteHeader);
      final decrypted = await crypto.decryptBytes(ciphertext);
      expect(decrypted, equals(sqliteHeader));

      // Flip a ciphertext/tag bit -> must reject authentication tag
      final tampered = Uint8List.fromList(ciphertext);
      tampered[tampered.length - 1] ^= 0xFF;
      await expectLater(crypto.decryptBytes(tampered), throwsA(anything));

      // Wrong 256-bit key must fail authentication
      final wrongKeyCrypto = DatabaseBackupCrypto(
        overrideKey: Uint8List.fromList(List<int>.filled(32, 7)),
      );
      await expectLater(
        wrongKeyCrypto.decryptBytes(ciphertext),
        throwsA(anything),
      );

      // PBKDF2 passphrase derivation checks
      expect(
        () => DatabaseBackupCrypto.deriveKeyFromPassphrase('', Uint8List(16)),
        throwsFormatException,
      );
      final derived = DatabaseBackupCrypto.deriveKeyFromPassphrase(
        'StrongBackupPassphrase!',
        Uint8List(16),
        iterations: 1000,
      );
      expect(derived.length, 32);
    });
  });

  group('DatabaseJsonExportService bounds validation', () {
    late CoozyDatabase db;
    late DatabaseJsonExportService service;

    setUp(() {
      db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
      service = DatabaseJsonExportService(db);
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'rejects negative prices, over-100% tax rates, and non-numeric tampering',
      () async {
        final maliciousTaxPayload = jsonEncode({
          'taxes': [
            {'name': 'EvilTax', 'ratePercent': 150.0},
          ],
        });
        await expectLater(
          service.importFromJsonString(maliciousTaxPayload),
          throwsFormatException,
        );

        final negativePricePayload = jsonEncode({
          'menu_items': [
            {'name': 'Latte', 'sellingPrice': -5.0},
          ],
        });
        await expectLater(
          service.importFromJsonString(negativePricePayload),
          throwsFormatException,
        );

        final badIdPayload = jsonEncode({
          'table_info': [
            {'id': -1, 'tableLabel': 'T1'},
          ],
        });
        await expectLater(
          service.importFromJsonString(badIdPayload),
          throwsFormatException,
        );
      },
    );
  });

  group('LocalP2pSyncService network & payload guards', () {
    test('validates LAN hosts, ports, beacon sender IP, upgrade token, and PUSH_ORDER bounds', () {
      expect(LocalP2pSyncService.isValidSyncHost('192.168.1.45'), isTrue);
      expect(LocalP2pSyncService.isValidSyncHost('10.0.2.15'), isTrue);
      expect(LocalP2pSyncService.isValidSyncHost('172.16.5.4'), isTrue);
      expect(LocalP2pSyncService.isValidSyncHost('127.0.0.1'), isTrue);
      expect(LocalP2pSyncService.isValidSyncHost('8.8.8.8'), isFalse);
      expect(LocalP2pSyncService.isValidSyncHost('0.0.0.0'), isFalse);
      expect(LocalP2pSyncService.isValidSyncHost('255.255.255.255'), isFalse);
      expect(LocalP2pSyncService.isValidSyncHost('224.0.0.1'), isFalse);

      expect(LocalP2pSyncService.isValidSyncPort(8899), isTrue);
      expect(LocalP2pSyncService.isValidSyncPort(80), isFalse);
      expect(LocalP2pSyncService.isValidSyncPort(70000), isFalse);

      // Sender mismatch rejects spoofed UDP beacons
      expect(
        LocalP2pSyncService.parseDiscoveryBeacon(
          'COOZY_HUB:192.168.1.50:8899',
          senderAddress: '192.168.1.50',
        ),
        isNotNull,
      );
      expect(
        LocalP2pSyncService.parseDiscoveryBeacon(
          'COOZY_HUB:192.168.1.50:8899',
          senderAddress: '192.168.1.99',
        ),
        isNull,
      );
      expect(
        LocalP2pSyncService.parseDiscoveryBeacon('COOZY_HUB:8.8.8.8:8899'),
        isNull,
      );

      // Constant-time pairing token check
      expect(
        LocalP2pSyncService.isAuthorizedUpgradeRequest(
          providedToken: 'secret-token-123',
          expectedToken: 'secret-token-123',
        ),
        isTrue,
      );
      expect(
        LocalP2pSyncService.isAuthorizedUpgradeRequest(
          providedToken: '',
          expectedToken: '',
        ),
        isFalse,
      );
      expect(
        LocalP2pSyncService.isAuthorizedUpgradeRequest(
          providedToken: 'wrong',
          expectedToken: 'secret-token-123',
        ),
        isFalse,
      );

      // PUSH_ORDER payload validation
      final validOrder = LocalP2pSyncService.validatePushOrderPayload({
        'type': 'PUSH_ORDER',
        'order': {
          'hashId': 'ord-123',
          'grandTotal': 250.0,
          'subtotalAmount': 250.0,
          'status': 'preparing',
          'unexpected': 'ignored',
        },
        'items': [
          {
            'itemId': 1,
            'quantity': 2,
            'sellingPrice': 125.0,
            'status': 'pending',
          },
        ],
      });
      expect(validOrder, isNotNull);
      expect(validOrder!.order.containsKey('unexpected'), isFalse);

      expect(
        LocalP2pSyncService.validatePushOrderPayload({
          'order': {'hashId': 'ord-123'},
          'items': [
            {'itemId': 1, 'quantity': -5, 'sellingPrice': 10.0},
          ],
        }),
        isNull,
      );

      expect(
        LocalP2pSyncService.validateUpdateItemStatusPayload({
          'itemId': 1,
          'status': 'ready',
        }),
        isNotNull,
      );
      expect(
        LocalP2pSyncService.validateUpdateItemStatusPayload({
          'itemId': -1,
          'status': 'ready',
        }),
        isNull,
      );
      expect(
        LocalP2pSyncService.validateUpdateItemStatusPayload({
          'itemId': 1,
          'status': 'free_order_hack',
        }),
        isNull,
      );
    });
  });

  group('ESC/POS, Printer, and Currency API sanitization', () {
    test('strips ESC/GS/DLE/control bytes from printer strings', () {
      const injected = 'Latte\x1B@\x1DVA0\x10\x04\nExtra\tHot\x00';
      final cleaned = EscPosTicketBuilder.sanitizeEscPosText(injected);
      expect(cleaned.contains('\x1B'), isFalse);
      expect(cleaned.contains('\x1D'), isFalse);
      expect(cleaned.contains('\x10'), isFalse);
      expect(cleaned.contains('\x00'), isFalse);
      expect(cleaned, equals('Latte@VA0 Extra Hot'));
    });

    test('validates printer targets, Bluetooth MACs, and currency codes', () {
      expect(
        ThermalPrinterService.isValidPrinterTarget(
          host: '192.168.1.200',
          port: 9100,
        ),
        isTrue,
      );
      expect(
        ThermalPrinterService.isValidPrinterTarget(host: '8.8.8.8', port: 9100),
        isFalse,
      );
      expect(
        ThermalPrinterService.isValidPrinterTarget(
          host: '192.168.1.200',
          port: 0,
        ),
        isFalse,
      );
      expect(
        ThermalPrinterService.isValidBluetoothMac('AA:BB:CC:DD:EE:FF'),
        isTrue,
      );
      expect(ThermalPrinterService.isValidBluetoothMac('not-a-mac'), isFalse);

      expect(CurrencyExchangeApiService.sanitizeCurrencyCode(' USD '), 'usd');
      expect(
        CurrencyExchangeApiService.sanitizeCurrencyCode('../../etc'),
        isNull,
      );
      expect(
        CurrencyExchangeApiService.sanitizeCurrencyCode('usd?foo=1'),
        isNull,
      );
    });
  });

  group('UrlLaunchValidator & PathSecurityHelper', () {
    test('enforces external http/https/tel allowlists and blocks unsafe schemes/userinfo', () {
      expect(
        UrlLaunchValidator.parseSafeExternalHttpUri(
          'https://coozy.example/menu',
        )?.scheme,
        'https',
      );
      expect(
        UrlLaunchValidator.parseSafeExternalHttpUri('javascript:alert(1)'),
        isNull,
      );
      expect(
        UrlLaunchValidator.parseSafeExternalHttpUri('file:///etc/passwd'),
        isNull,
      );
      expect(
        UrlLaunchValidator.parseSafeExternalHttpUri(
          'https://user:pass@evil.example',
        ),
        isNull,
      );
      expect(
        UrlLaunchValidator.parseSafeTelUri('+91 99747-76639')?.scheme,
        'tel',
      );
      expect(UrlLaunchValidator.parseSafeTelUri('12'), isNull);
    });

    test(
      'blocks path traversal, Windows/POSIX escapes, and control characters',
      () {
        expect(
          PathSecurityHelper.sanitizeFilename('../../etc/passwd.pdf'),
          'passwd.pdf',
        );
        expect(
          PathSecurityHelper.sanitizeFilename(r'..\..\evil\receipt.pdf'),
          'receipt.pdf',
        );
        expect(
          () => PathSecurityHelper.sanitizeFilename('bad\x00file.pdf'),
          throwsArgumentError,
        );

        final baseDir = p.join('/tmp', 'coozy_test_sandbox');
        expect(
          PathSecurityHelper.resolveContainedPath(
            baseDirectory: baseDir,
            relativeFileName: 'receipts/inv_1.pdf',
          ),
          p.canonicalize(p.join(baseDir, 'receipts', 'inv_1.pdf')),
        );
        expect(
          () => PathSecurityHelper.resolveContainedPath(
            baseDirectory: baseDir,
            relativeFileName: '../outside.pdf',
          ),
          throwsArgumentError,
        );
        expect(
          () => PathSecurityHelper.resolveContainedPath(
            baseDirectory: baseDir,
            relativeFileName: '/etc/passwd',
          ),
          throwsArgumentError,
        );
      },
    );
  });

  group('CheckoutCalculator & BillCalculator non-negative guards', () {
    const calculator = CheckoutCalculator();
    const billCalculator = shared.BillCalculator();

    test(
      'neutralizes negative/NaN/over-100% discounts, taxes, charges, and tips',
      () {
        final summary = calculator.calculate(
          cartItems: const [
            CartItem(id: '1', name: 'Coffee', quantity: 1, unitPrice: 100.0),
          ],
          appliedTaxes: const [
            Tax(id: 't1', name: 'NegTax', ratePercent: -10.0),
          ],
          appliedDiscounts: const [
            Discount(
              id: 'd1',
              name: 'NegDiscount',
              value: -50.0,
              isPercentage: false,
            ),
            Discount(
              id: 'd2',
              name: 'HugePct',
              value: 250.0,
              isPercentage: true,
            ),
          ],
          appliedOtherCharges: const [
            ExtraCharge(
              id: 'c1',
              name: 'NaNFee',
              value: double.nan,
              isPercentage: false,
            ),
          ],
          tipAmount: -25.0,
          isRoundOffEnabled: false,
        );

        expect(summary.totalDiscounts, lessThanOrEqualTo(summary.subtotal));
        expect(summary.totalTaxes, 0.0);
        expect(summary.totalOtherCharges, 0.0);
        expect(summary.tipAmount, 0.0);
        expect(summary.grandTotal, greaterThanOrEqualTo(0.0));

        final bill = billCalculator.calculate(
          subtotal: 200.0,
          appliedTaxes: const [
            shared.Tax(id: 't1', name: 'NegTax', ratePercent: -5.0),
          ],
          appliedDiscounts: const [
            shared.Discount(
              id: 'd1',
              name: 'NegDiscount',
              value: -100.0,
              isPercentage: false,
            ),
            shared.Discount(
              id: 'd2',
              name: 'HugeDiscount',
              value: 500.0,
              isPercentage: false,
            ),
          ],
          appliedOtherCharges: const [
            shared.ExtraCharge(
              id: 'c1',
              name: 'NegFee',
              value: -20.0,
              isPercentage: false,
            ),
          ],
          tipAmount: double.infinity,
          isRoundOffEnabled: false,
        );

        expect(bill.totalDiscounts, 200.0);
        expect(bill.taxableBase, 0.0);
        expect(bill.totalTaxes, 0.0);
        expect(bill.totalOtherCharges, 0.0);
        expect(bill.tipAmount, 0.0);
        expect(bill.grandTotal, 0.0);
      },
    );
  });

  group('Phase 3 hardening: CZBK3 portable backup, CSV formula neutralization, printer DNS & JSON PII', () {
    test('CZBK3 portable passphrase backup roundtrips and rejects wrong passphrase/tampering', () {
      final crypto = DatabaseBackupCrypto();
      final payload = Uint8List.fromList([
        ...utf8.encode('SQLite format 3\x00'),
        10,
        20,
        30,
      ]);
      final envelope = crypto.encryptBytesWithPassphrase(
        payload,
        'MyPortablePassphrase!42',
        iterations: 1000,
      );
      expect(utf8.decode(envelope.sublist(0, 5)), 'CZBK3');
      expect(
        crypto.decryptBytesWithPassphrase(
          envelope,
          'MyPortablePassphrase!42',
          iterations: 1000,
        ),
        equals(payload),
      );
      expect(
        () => crypto.decryptBytesWithPassphrase(
          envelope,
          'WrongPassphrase',
          iterations: 1000,
        ),
        throwsA(anything),
      );
      final tampered = Uint8List.fromList(envelope);
      tampered[tampered.length - 1] ^= 0xFF;
      expect(
        () => crypto.decryptBytesWithPassphrase(
          tampered,
          'MyPortablePassphrase!42',
          iterations: 1000,
        ),
        throwsA(anything),
      );
    });

    test(
      'neutralizes CSV formula prefixes while preserving negative numbers',
      () {
        expect(ReportExportService.sanitizeCsvValue('=CMD()'), "'=CMD()");
        expect(ReportExportService.sanitizeCsvValue('+SUM(A1)'), "'+SUM(A1)");
        expect(ReportExportService.sanitizeCsvValue('@SUM(1,1)'), "'@SUM(1,1)");
        expect(ReportExportService.sanitizeCsvValue('-1+1'), "'-1+1");
        expect(ReportExportService.sanitizeCsvValue('\t=1+1'), "'\t=1+1");
        expect(
          ReportExportService.sanitizeCsvValue('  =HYPERLINK()'),
          "'  =HYPERLINK()",
        );
        expect(ReportExportService.sanitizeCsvValue('-42.50'), '-42.50');
        expect(ReportExportService.sanitizeCsvValue('Latte'), 'Latte');
      },
    );

    test('restricts thermal printer hostnames to local LAN/.local names', () {
      expect(
        ThermalPrinterService.isValidPrinterTarget(
          host: 'kitchen-printer.local',
          port: 9100,
        ),
        isTrue,
      );
      expect(
        ThermalPrinterService.isValidPrinterTarget(
          host: 'receiptprinter',
          port: 9100,
        ),
        isTrue,
      );
      expect(
        ThermalPrinterService.isValidPrinterTarget(
          host: 'attacker.example.com',
          port: 9100,
        ),
        isFalse,
      );
    });

    test('redacts sensitive employee PII in JSON export by default', () async {
      final db = CoozyDatabase.withQueryExecutor(NativeDatabase.memory());
      addTearDown(db.close);
      await db
          .into(db.employeesTable)
          .insert(
            EmployeesTableCompanion.insert(
              name: const drift.Value('Alex'),
              phoneNumber: const drift.Value('9999999999'),
              isoCode: const drift.Value('+91'),
              idProof: const drift.Value('Aadhaar'),
              idProofNumber: const drift.Value('1234-5678-9012'),
              salary: const drift.Value(45000.0),
              addressLine1: const drift.Value('123 Secret St'),
            ),
          );
      final service = DatabaseJsonExportService(db);
      final redacted = await service.exportAllTablesToJson();
      final emp = (redacted['employees'] as List).first as Map<String, dynamic>;
      expect(emp['idProof'], isNull);
      expect(emp['idProofNumber'], isNull);
      expect(emp['salary'], isNull);
      expect(emp['addressLine1'], isNull);
      expect(emp['addressLine2'], isNull);

      final full = await service.exportAllTablesToJson(
        includeSensitiveStaffPii: true,
      );
      final fullEmp = (full['employees'] as List).first as Map<String, dynamic>;
      expect(fullEmp['idProof'], 'Aadhaar');
      expect(fullEmp['idProofNumber'], '1234-5678-9012');
      expect(fullEmp['salary'], 45000.0);
      expect(fullEmp['addressLine1'], '123 Secret St');
    });
  });
}
