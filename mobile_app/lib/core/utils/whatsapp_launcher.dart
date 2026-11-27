import 'package:url_launcher/url_launcher.dart';

enum ReminderStage { dueSoon, dueToday, overdue }

class WhatsAppLauncher {
  static String formatPakistanPhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'\D'), '');
    if (cleaned.startsWith('03') && cleaned.length == 11) {
      return '92${cleaned.substring(1)}';
    } else if (cleaned.startsWith('923') && cleaned.length == 12) {
      return cleaned;
    } else if (cleaned.startsWith('3') && cleaned.length == 10) {
      return '92$cleaned';
    }
    return cleaned;
  }

  static String buildReminderMessage({
    required ReminderStage stage,
    required String customerName,
    required String packageName,
    required int amountPkr,
    required String billingMonthLabel,
    required String dueDateLabel,
  }) {
    switch (stage) {
      case ReminderStage.dueSoon:
        return 'Hello $customerName,\n\n'
            'Friendly reminder from NexGen Telecommunication that your monthly bill of PKR $amountPkr for $packageName ($billingMonthLabel) is due in 3 days on $dueDateLabel.\n\n'
            'Please clear your dues on time to ensure uninterrupted high-speed internet.\n\n'
            'Thank you!';
      case ReminderStage.dueToday:
        return 'Hello $customerName,\n\n'
            'Your NexGen Telecommunication bill of PKR $amountPkr for $packageName ($billingMonthLabel) is due TODAY ($dueDateLabel).\n\n'
            'Please make your payment promptly to keep your connection active.\n\n'
            'Thank you!';
      case ReminderStage.overdue:
        return 'Dear $customerName,\n\n'
            'Your NexGen Telecommunication bill of PKR $amountPkr for $packageName ($billingMonthLabel) is overdue (Due: $dueDateLabel).\n\n'
            'Your internet connection is at risk of temporary suspension. Please pay immediately or share your payment screenshot proof.\n\n'
            'Thank you!';
    }
  }

  static Future<bool> openWhatsAppReminder({
    required String phone,
    required ReminderStage stage,
    required String customerName,
    required String packageName,
    required int amountPkr,
    required String billingMonthLabel,
    required String dueDateLabel,
  }) async {
    try {
      final formattedPhone = formatPakistanPhone(phone);
      final message = buildReminderMessage(
        stage: stage,
        customerName: customerName,
        packageName: packageName,
        amountPkr: amountPkr,
        billingMonthLabel: billingMonthLabel,
        dueDateLabel: dueDateLabel,
      );

      final uri = Uri.parse(
        'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
      );

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      return launched;
    } catch (_) {
      return false;
    }
  }
}
