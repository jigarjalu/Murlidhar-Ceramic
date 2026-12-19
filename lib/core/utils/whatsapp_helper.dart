import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants/app_config.dart';
import '../../data/models/enquiry_model.dart';
import 'external_url_validator.dart';

/// WhatsApp utility class that builds Gujarati WhatsApp messages
/// and opens WhatsApp directly or via wa.me browser link with snackbar fallback.
class WhatsAppHelper {
  WhatsAppHelper._();

  /// Build single item enquiry message (excludes email/UID/private fields)
  static String buildSingleItemMessage({
    required String userName,
    required String itemName,
    required String category,
    required String size,
    required String finish,
  }) {
    final safeName = ExternalUrlValidator.sanitizeMessageText(
      userName,
      maxLength: 80,
    );
    final displayName = safeName.isEmpty ? 'Customer' : safeName;
    final buffer = StringBuffer();
    buffer.writeln('નમસ્તે Murlidhar, હું $displayName છું. મને આ આઇટમ વિશે માહિતી જોઈએ છે:');
    buffer.writeln('Item: ${ExternalUrlValidator.sanitizeMessageText(itemName, maxLength: 120)}');
    buffer.writeln('Category: ${ExternalUrlValidator.sanitizeMessageText(category, maxLength: 100)}');
    buffer.writeln('Size: ${ExternalUrlValidator.sanitizeMessageText(size, maxLength: 60)}');
    buffer.writeln('Finish: ${ExternalUrlValidator.sanitizeMessageText(finish, maxLength: 60)}');
    buffer.write('કૃપા કરીને ભાવ અને ઉપલબ્ધતા જણાવશો.');
    return buffer.toString();
  }

  /// Build multi-item enquiry message from Enquiry List
  static String buildMultiItemMessage({
    required String userName,
    required List<EnquiryItem> items,
  }) {
    final safeName = ExternalUrlValidator.sanitizeMessageText(
      userName,
      maxLength: 80,
    );
    final displayName = safeName.isEmpty ? 'Customer' : safeName;
    final buffer = StringBuffer();
    buffer.writeln('નમસ્તે Murlidhar, હું $displayName છું. મને આ આઇટમ વિશે માહિતી જોઈએ છે:');
    for (int i = 0; i < items.length; i++) {
      final it = items[i];
      buffer.writeln('\n[${i + 1}] Item: ${it.productNameGujarati} (${it.productNameEnglish})');
      buffer.writeln('Category: ${it.categoryName}');
      buffer.writeln('Size: ${it.selectedSize}');
      buffer.writeln('Finish: ${it.selectedFinish}');
      if (it.note != null && it.note!.trim().isNotEmpty) {
        buffer.writeln('Note: ${ExternalUrlValidator.sanitizeMessageText(it.note!, maxLength: 200)}');
      }
    }
    buffer.writeln('\nકૃપા કરીને ભાવ અને ઉપલબ્ધતા જણાવશો.');
    return buffer.toString().trim();
  }

  /// Build general enquiry message
  static String buildGeneralInquiryMessage({
    required String userName,
    required String inquiryDetails,
  }) {
    final safeName = ExternalUrlValidator.sanitizeMessageText(
      userName,
      maxLength: 80,
    );
    final displayName = safeName.isEmpty ? 'Customer' : safeName;
    final safeDetails = ExternalUrlValidator.sanitizeMessageText(
      inquiryDetails,
      maxLength: 1000,
    );
    final buffer = StringBuffer();
    buffer.writeln('નમસ્તે Murlidhar, હું $displayName છું.');
    buffer.writeln('મને નીચે મુજબ પૂછપરછ છે:');
    buffer.writeln(safeDetails);
    buffer.write('\nકૃપા કરીને માર્ગદર્શન આપશો.');
    return buffer.toString();
  }

  /// Build direct WhatsApp app URI
  static Uri buildWhatsAppUri(String message) {
    final safeMessage = ExternalUrlValidator.sanitizeMessageText(
      message,
      maxLength: 2500,
    );
    final encodedMessage = Uri.encodeComponent(safeMessage);
    return Uri.parse(
      'whatsapp://send?phone=${AppConfig.whatsappNumber}&text=$encodedMessage',
    );
  }

  /// Build https://wa.me fallback URI
  static Uri buildWebFallbackUri(String message) {
    final safeMessage = ExternalUrlValidator.sanitizeMessageText(
      message,
      maxLength: 2500,
    );
    final encodedMessage = Uri.encodeComponent(safeMessage);
    return Uri.parse('${AppConfig.whatsappUrl}?text=$encodedMessage');
  }

  /// Launch WhatsApp with given text, fallback to browser link and snackbar
  static Future<bool> launchWhatsApp({
    required BuildContext context,
    required String message,
  }) async {
    // Direct whatsapp URL scheme
    final whatsappSchemeUri = buildWhatsAppUri(message);
    // Web fallback URL
    final webFallbackUri = buildWebFallbackUri(message);

    try {
      if (ExternalUrlValidator.isAllowedExternalUri(whatsappSchemeUri) &&
          await canLaunchUrl(whatsappSchemeUri)) {
        return await launchUrl(whatsappSchemeUri, mode: LaunchMode.externalApplication);
      } else if (ExternalUrlValidator.isAllowedExternalUri(webFallbackUri) &&
          await canLaunchUrl(webFallbackUri)) {
        final success = await launchUrl(webFallbackUri, mode: LaunchMode.externalApplication);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp એપ્લિકેશન ન મળતાં બ્રાઉઝરમાં ખોલવામાં આવ્યું.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
        return success;
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp ખોલી શકાયું નથી. કૃપા કરીને +91 9979079013 પર સીધો સંપર્ક કરો.'),
              duration: Duration(seconds: 4),
            ),
          );
        }
        return false;
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp ખોલવામાં સમસ્યા આવી.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
      return false;
    }
  }
}
