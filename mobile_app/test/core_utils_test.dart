import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_app/core/utils/image_compressor.dart';
import 'package:mobile_app/core/utils/whatsapp_launcher.dart';

void main() {
  group('WhatsAppLauncher & Phone / WhatsApp Formatting Tests', () {
    test('formatPakistanPhone normalizes various Pakistani phone number formats', () {
      expect(WhatsAppLauncher.formatPakistanPhone('03014445566'), '923014445566');
      expect(WhatsAppLauncher.formatPakistanPhone('0325-0778139'), '923250778139');
      expect(WhatsAppLauncher.formatPakistanPhone('+923016709130'), '923016709130');
      expect(WhatsAppLauncher.formatPakistanPhone('3014445566'), '923014445566');
      expect(WhatsAppLauncher.formatPakistanPhone('923014445566'), '923014445566');
    });

    test('buildReminderMessage generates correct messages for all reminder stages and PKR amounts (0, 1500, 2400, 125000)', () {
      final amounts = [0, 1500, 2400, 125000];

      for (final amount in amounts) {
        // Due Soon test
        final dueSoonMsg = WhatsAppLauncher.buildReminderMessage(
          stage: ReminderStage.dueSoon,
          customerName: 'Ali Khan',
          packageName: '10 Mbps Fiber',
          amountPkr: amount,
          billingMonthLabel: 'November 2026',
          dueDateLabel: '10 Nov 2026',
        );
        expect(dueSoonMsg, contains('Ali Khan'));
        expect(dueSoonMsg, contains('PKR $amount'));
        expect(dueSoonMsg, contains('due in 3 days'));

        // Due Today test
        final dueTodayMsg = WhatsAppLauncher.buildReminderMessage(
          stage: ReminderStage.dueToday,
          customerName: 'Ali Khan',
          packageName: '10 Mbps Fiber',
          amountPkr: amount,
          billingMonthLabel: 'November 2026',
          dueDateLabel: '10 Nov 2026',
        );
        expect(dueTodayMsg, contains('Ali Khan'));
        expect(dueTodayMsg, contains('PKR $amount'));
        expect(dueTodayMsg, contains('due TODAY'));

        // Overdue test
        final overdueMsg = WhatsAppLauncher.buildReminderMessage(
          stage: ReminderStage.overdue,
          customerName: 'Ali Khan',
          packageName: '10 Mbps Fiber',
          amountPkr: amount,
          billingMonthLabel: 'November 2026',
          dueDateLabel: '10 Nov 2026',
        );
        expect(overdueMsg, contains('Ali Khan'));
        expect(overdueMsg, contains('PKR $amount'));
        expect(overdueMsg, contains('overdue'));
      }
    });

    test('ReminderStage enum values are correctly defined', () {
      expect(ReminderStage.values.length, 3);
      expect(ReminderStage.dueSoon, isNotNull);
      expect(ReminderStage.dueToday, isNotNull);
      expect(ReminderStage.overdue, isNotNull);
    });
  });

  group('Billing Cycle & Date Logic Simulation Tests', () {
    test('Fixed 1st-of-month billing cycle and 10th-of-month due date calculations', () {
      final billingCycleStart = DateTime(2026, 11, 1);
      final dueDate = DateTime(2026, 11, 10);

      expect(billingCycleStart.day, 1);
      expect(billingCycleStart.month, 11);
      expect(billingCycleStart.year, 2026);

      expect(dueDate.day, 10);
      expect(dueDate.month, 11);
      expect(dueDate.year, 2026);

      // Reminder stages relative to due date (10 Nov 2026)
      // Due Soon: 3 days before due date (7 Nov 2026)
      final dueSoonDate = dueDate.subtract(const Duration(days: 3));
      expect(dueSoonDate.day, 7);

      // Due Today: on the 10th (10 Nov 2026)
      final dueTodayDate = DateTime(2026, 11, 10);
      expect(dueTodayDate.day, 10);

      // Overdue: after the 10th (11 Nov 2026 onwards)
      final overdueDate = dueDate.add(const Duration(days: 1));
      expect(overdueDate.day, 11);
      expect(overdueDate.isAfter(dueDate), isTrue);
    });
  });

  group('ImageCompressor class presence test', () {
    test('ImageCompressor static method signature exists', () {
      expect(ImageCompressor.compressProofImage, isA<Function>());
    });
  });
}
