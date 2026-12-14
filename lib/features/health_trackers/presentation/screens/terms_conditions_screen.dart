import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:diet2dine/core/firebase/firebase_config.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Terms & Conditions',
          style: AppTypography.serifHeading(fontSize: 22),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NourishCard(
                  backgroundColor: AppColors.peachSurface,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      ClipOval(
                        child: Image.asset(
                          'assets/images/diet2dine_logo.png',
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Icon(
                              Icons.gavel_rounded,
                              color: AppColors.primary,
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'TERMS & CONDITIONS',
                        textAlign: TextAlign.center,
                        style: AppTypography.serifHeading(
                          fontSize: 22,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Welcome to Diet2Dine (D2D). These Terms & Conditions govern your access to and use of the Diet2Dine mobile application, website and nutrition services.',
                        textAlign: TextAlign.center,
                        style: AppTypography.body(fontSize: 14),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'By registering, accessing, or using the Diet2Dine application, you confirm that you have read and understood these Terms & Conditions and agree to abide by them. We kindly request you to review them carefully before proceeding. If you have any questions or concerns, please feel free to contact us.',
                        textAlign: TextAlign.center,
                        style: AppTypography.caption(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                NourishCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _TermsSection(
                        title: '1. About Our Services',
                        paragraphs: [
                          'Diet2Dine provides personalized nutrition and dietary services designed to support individuals in achieving their health and wellness goals.',
                          'Our services may include:',
                        ],
                        bullets: [
                          'Personalized diet plans based on individual health profiles and goals.',
                          'One-to-one online nutrition consultations.',
                          'Weekly progress monitoring and follow-up support.',
                          'Food, nutrition and lifestyle recommendations.',
                          'Weight management and metabolic health support.',
                          'Meal tracking, progress tracking and other app-based features.',
                        ],
                        footer:
                            'The availability of services and features depends on the program selected by the user.',
                      ),
                      const _TermsSection(
                        title: '2. Medical Disclaimer',
                        paragraphs: [
                          'Diet2Dine provides nutrition education, dietary planning and general wellness support based on the scientific evidence and the information shared by the client.',
                        ],
                        bullets: [
                          'Our services do not replace medical consultation, diagnosis, treatment or care provided by a qualified medical practitioner.',
                          'Diet2Dine does not diagnose, treat or cure any disease or medical condition.',
                          'Users with existing medical conditions, ongoing treatments or prescribed medications should consult their treating physician before making significant dietary or lifestyle changes.',
                          'Users must not discontinue, modify or delay prescribed medication or medical treatment based on any information provided through the app or our services.',
                          'In case of medical emergencies, users should immediately seek appropriate medical attention rather than relying on the app or online consultations.',
                        ],
                        footer:
                            'Individual dietary recommendations are based on the information provided by the user.',
                      ),
                      const _TermsSection(
                        title: '3. User Eligibility & Account Registration',
                        bullets: [
                          'Users must be at least 18 years old to independently register and purchase services.',
                          'Individuals below 18 years may use the services only through a parent or legal guardian, subject to applicable laws and guardian consent.',
                          'Users must provide accurate, complete and updated information during registration.',
                          'Users are responsible for maintaining the confidentiality of their login credentials.',
                          'Account access must not be shared, sold or transferred to another individual.',
                          'Users must notify Diet2Dine if they suspect unauthorized access to their account.',
                        ],
                        footer:
                            'Diet2Dine reserves the right to suspend accounts containing inaccurate information or accounts used in violation of these Terms.',
                      ),
                      const _TermsSection(
                        title: '4. Consultations & Program Policies',
                        bullets: [
                          'All consultations are conducted by prior appointment.',
                          'Consultations are primarily provided online through approved communication platforms.',
                          'Program inclusions, duration and follow-up frequency will depend on the package selected.',
                          'Personalized diet plans are prepared based on the user\'s health information, dietary preferences, lifestyle and stated goals.',
                          'Diet plans and consultations are strictly individual-specific and non-transferable.',
                          'Sharing, copying, distributing or using another person\'s personalized diet plan without authorization is not permitted.',
                          'Follow-up support will be provided only during the active program period and according to the selected package.',
                          'Any additional services outside the selected package may attract additional charges.',
                        ],
                      ),
                      const _TermsSection(
                        title: '5. Payments, Cancellations & Refund Policy',
                        bullets: [
                          'Full payment must be completed before the commencement of the selected program, unless an approved instalment option is available.',
                          'Instalment options, where offered, must follow the agreed payment schedule.',
                          'For approved instalment plans, the first instalment must be paid before the program starts, and the remaining amount must be cleared within the agreed period.',
                          'Services will be activated only after successful payment confirmation.',
                          'Once the program has commenced, payments are non-refundable, except where a refund is required under applicable law or expressly approved by Diet2Dine.',
                          'Consultation rescheduling requests must be communicated in advance and are subject to availability.',
                          'Failure to attend a scheduled consultation without prior notice may be treated as a missed appointment.',
                          'Any applicable cancellation or rescheduling charges will be communicated before booking.',
                        ],
                      ),
                      const _TermsSection(
                        title: '6. Program Pause / Freeze Policy',
                        bullets: [
                          'Users facing genuine medical or personal emergencies may request a temporary pause of their active program.',
                          'Supporting documents may be requested where reasonably necessary.',
                          'All pause requests are subject to review and approval by Diet2Dine.',
                          'The approved pause duration and revised program end date will be communicated to the user.',
                          'A program cannot be transferred to another individual during a pause.',
                          'A pause request does not automatically qualify the user for a refund.',
                        ],
                      ),
                      const _TermsSection(
                        title: '7. User Responsibilities',
                        paragraphs: ['Users are responsible for:'],
                        bullets: [
                          'Providing complete and accurate medical history, current health conditions, medications, allergies and relevant laboratory reports.',
                          'Informing the nutritionist about any changes in health status, medication or dietary restrictions.',
                          'Following the personalized recommendations responsibly and communicating any difficulties.',
                          'Attending scheduled consultations and participating in follow-up assessments.',
                          'Updating weight, measurements, food records and other requested progress information accurately.',
                          'Seeking medical advice whenever necessary.',
                        ],
                        footer:
                            'Users should not independently make significant changes to prescribed dietary recommendations without discussing them with their nutritionist.',
                      ),
                      const _TermsSection(
                        title: '8. Health Information & Progress Tracking',
                        paragraphs: [
                          'Diet2Dine may provide features that allow users to record and monitor:',
                        ],
                        bullets: [
                          'Body weight and body measurements.',
                          'Food and meal intake.',
                          'Daily water consumption.',
                          'Physical activity and step count, where available.',
                          'Health reports and laboratory values.',
                          'Program progress and other wellness-related information.',
                        ],
                        footer:
                            'The accuracy of the information displayed depends on the data entered by the user and, where applicable, information received from connected devices or third-party services.\n\nProgress tracking is intended for informational and monitoring purposes and should not be considered a medical assessment.',
                      ),
                      const _TermsSection(
                        title: '9. Privacy & Confidentiality',
                        paragraphs: [
                          'Diet2Dine respects the privacy of its users and is committed to protecting their personal and health-related information.',
                          'Information collected may include:',
                        ],
                        bullets: [
                          'Name, email address and mobile number.',
                          'Age, gender and other relevant profile information.',
                          'Health history, medical reports and dietary preferences.',
                          'Weight, measurements and progress records.',
                          'Consultation details and communication records.',
                          'Payment and transaction-related information.',
                        ],
                        subSections: [
                          _TermsSubSection(
                            heading: 'Purpose of Data Collection',
                            body:
                                'Such information may be collected and processed for account management, providing personalized nutrition services, preparing diet plans, monitoring progress, customer support, payment processing and improving application functionality.',
                          ),
                          _TermsSubSection(
                            heading: 'Data Sharing & Confidentiality',
                            body:
                                'We may use authorized third-party service providers for hosting, payment processing, communication and application functionality, subject to appropriate safeguards.\n\nDiet2Dine does not sell users\' personal information to third parties. Personal information will only be shared where necessary for service delivery, with user consent where required, or as permitted by applicable law.',
                          ),
                          _TermsSubSection(
                            heading: 'Data Security & User Rights',
                            body:
                                'We take reasonable measures to protect users\' personal and health-related information against unauthorized access, misuse, loss or disclosure.\n\nUsers may request access to, correction of or deletion of their personal information, or withdraw their consent, subject to applicable legal requirements.',
                          ),
                        ],
                      ),
                      const _TermsSection(
                        title: '10. Results & Individual Variations',
                        paragraphs: [
                          'Diet2Dine follows an individualized and sustainable approach to nutrition.',
                          'However:',
                        ],
                        bullets: [
                          'Weight loss, weight gain, metabolic improvements and other health outcomes vary between individuals.',
                          'Results depend on several factors, including health status, consistency, lifestyle, genetics, medication and other individual circumstances.',
                          'Diet2Dine does not guarantee specific weight loss, measurements, laboratory improvements or health outcomes within a particular timeframe.',
                          'Before-and-after results or testimonials shared by other clients should not be interpreted as guaranteed outcomes.',
                        ],
                      ),
                      const _TermsSection(
                        title: '11. Intellectual Property Rights',
                        paragraphs: [
                          'All content available through the Diet2Dine application and services, including diet plans, meal recommendations, educational materials, graphics, videos, logos, written content and other resources, belongs to Diet2Dine or its respective licensors.',
                          'Users are granted a limited, personal and non-transferable right to access and use such content for their individual purposes.',
                          'Users must not:',
                        ],
                        bullets: [
                          'Copy, reproduce or redistribute diet plans for commercial purposes.',
                          'Sell, share or publish paid program materials without written permission.',
                          'Modify or misuse Diet2Dine\'s branding, logos or copyrighted content.',
                          'Use application content to develop or promote competing commercial services without authorization.',
                        ],
                      ),
                      const _TermsSection(
                        title: '12. Prohibited Activities',
                        paragraphs: ['Users must not:'],
                        bullets: [
                          'Provide false or misleading health information.',
                          'Misuse the application or attempt unauthorized access.',
                          'Upload harmful, abusive, illegal or inappropriate content.',
                          'Harass, threaten or abuse Diet2Dine staff or nutrition professionals.',
                          'Interfere with the application\'s functionality or security.',
                          'Use another person\'s account or share account access without authorization.',
                        ],
                        footer:
                            'Diet2Dine reserves the right to investigate violations and take appropriate action.',
                      ),
                      const _TermsSection(
                        title: '13. Third-Party Services & Application Availability',
                        paragraphs: [
                          'Certain app features may depend on third-party platforms, payment gateways, device integrations or external service providers.',
                          'Diet2Dine is not responsible for interruptions caused by third-party services beyond its reasonable control.',
                          'We aim to maintain reliable application access but do not guarantee uninterrupted or error-free availability. Maintenance, technical issues, updates or circumstances beyond our control may temporarily affect access.',
                        ],
                      ),
                      const _TermsSection(
                        title: '14. Limitation of Liability',
                        paragraphs: [
                          'To the extent permitted by applicable law, Diet2Dine shall not be responsible for losses arising from:',
                        ],
                        bullets: [
                          'Inaccurate, incomplete or misleading information provided by users.',
                          'Failure to disclose relevant medical history or health conditions.',
                          'Failure to follow recommendations responsibly.',
                          'Independent changes to prescribed medication or medical treatment.',
                          'Technical interruptions or third-party service failures beyond our reasonable control.',
                          'Individual health outcomes that differ from expected results.',
                        ],
                        footer:
                            'Nothing in these Terms excludes or limits liability that cannot legally be excluded or limited under applicable law, including liability arising from negligence where such exclusion is prohibited.',
                      ),
                      const _TermsSection(
                        title: '15. Suspension & Termination',
                        paragraphs: [
                          'Diet2Dine reserves the right to suspend or terminate access to the application or services where:',
                        ],
                        bullets: [
                          'These Terms & Conditions are violated.',
                          'There is fraudulent activity or misuse of the application.',
                          'Users engage in abusive, threatening or inappropriate conduct.',
                          'Continued service provision is unsafe, unlawful or otherwise inappropriate.',
                        ],
                        footer:
                            'Where reasonably possible, users will be informed of the reason for suspension or termination.\n\nTermination does not automatically entitle the user to a refund. Refunds, if any, will be handled according to the applicable refund policy and law.',
                      ),
                      const _TermsSection(
                        title: '16. Changes to Terms & Conditions',
                        paragraphs: [
                          'Diet2Dine may revise these Terms & Conditions to reflect changes in services, application features, business practices or applicable laws.',
                          'Updated terms will be published through the application or other appropriate communication channels.',
                          'Continued use of the application after updated terms become effective will be subject to the revised terms, to the extent permitted by applicable law.',
                        ],
                      ),
                      const _TermsSection(
                        title: '17. Governing Law & Dispute Resolution',
                        paragraphs: [
                          'These Terms & Conditions shall be governed by the laws of India.',
                          'Any disputes arising from the use of the application or services shall first be addressed through good-faith communication between the user and Diet2Dine.',
                          'Where a dispute cannot be resolved amicably, it shall be subject to the jurisdiction of the competent courts in Coimbatore, Tamil Nadu, India, subject to applicable law.',
                        ],
                      ),
                      const _TermsSection(
                        title: '18. Contact & Customer Support',
                        paragraphs: [
                          'For questions, concerns, service-related queries or grievances, users may contact:',
                        ],
                        isLast: true,
                      ),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.peachSurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Diet2Dine (D2D)',
                              style: AppTypography.title(
                                fontSize: 15,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Founder: Rumetha G. S.\nDesignation: Head Nutritionist & Founder\nEmail: diettodine@gmail.com\nWhatsApp: +91 93633 82501',
                              style: AppTypography.body(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                NourishCard(
                  backgroundColor: AppColors.peachSurface,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'USER ACKNOWLEDGEMENT',
                        style: AppTypography.title(
                          fontSize: 16,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'By registering for or using the Diet2Dine application, I confirm that:',
                        style: AppTypography.body(fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      const _NumberedPoint(
                        number: '1',
                        text:
                            'I have read and understood these Terms & Conditions.',
                      ),
                      const _NumberedPoint(
                        number: '2',
                        text:
                            'I understand that Diet2Dine provides nutrition and wellness services and does not replace medical care.',
                      ),
                      const _NumberedPoint(
                        number: '3',
                        text:
                            'I agree to provide accurate health and personal information.',
                      ),
                      const _NumberedPoint(
                        number: '4',
                        text:
                            'I understand the payment, cancellation, refund and program policies.',
                      ),
                      const _NumberedPoint(
                        number: '5',
                        text:
                            'I agree to use the application and its services responsibly.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (FirebaseConfig.isFirebaseInitialized)
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: FirebaseConfig.firestore
                        .collection('clinic_config')
                        .doc('terms_and_conditions')
                        .snapshots(),
                    builder: (context, snap) {
                      final data = snap.data?.data();
                      final customAddendum =
                          (data?['customAddendum'] as String? ?? '').trim();
                      final effectiveDate =
                          (data?['effectiveDate'] as String? ?? '').trim();
                      final version =
                          (data?['version'] as String? ?? '').trim();
                      if (data == null ||
                          (customAddendum.isEmpty && version.isEmpty)) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: NourishCard(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.verified_user_outlined,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Clinic Policy Update${version.isNotEmpty ? ' ($version)' : ''}',
                                      style: AppTypography.title(
                                        fontSize: 15,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (effectiveDate.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Effective Date: $effectiveDate',
                                  style: AppTypography.caption(fontSize: 12),
                                ),
                              ],
                              if (customAddendum.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  customAddendum,
                                  style: AppTypography.body(fontSize: 14),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TermsSubSection {
  final String heading;
  final String body;

  const _TermsSubSection({required this.heading, required this.body});
}

class _TermsSection extends StatelessWidget {
  final String title;
  final List<String> paragraphs;
  final List<String> bullets;
  final List<_TermsSubSection> subSections;
  final String? footer;
  final bool isLast;

  const _TermsSection({
    required this.title,
    this.paragraphs = const [],
    this.bullets = const [],
    this.subSections = const [],
    this.footer,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 10 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.title(
              fontSize: 16,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < paragraphs.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Text(paragraphs[i], style: AppTypography.body(fontSize: 14)),
          ],
          if (bullets.isNotEmpty) ...[
            const SizedBox(height: 6),
            for (final item in bullets)
              Padding(
                padding: const EdgeInsets.only(bottom: 5, left: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '•  ',
                      style: AppTypography.body(
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: AppTypography.body(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          for (final sub in subSections) ...[
            const SizedBox(height: 10),
            Text(
              sub.heading,
              style: AppTypography.title(
                fontSize: 14.5,
                color: AppColors.textMain,
              ),
            ),
            const SizedBox(height: 4),
            Text(sub.body, style: AppTypography.body(fontSize: 14)),
          ],
          if (footer != null && footer!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(footer!, style: AppTypography.body(fontSize: 14)),
          ],
        ],
      ),
    );
  }
}

class _NumberedPoint extends StatelessWidget {
  final String number;
  final String text;

  const _NumberedPoint({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$number. ',
            style: AppTypography.title(
              fontSize: 14,
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: Text(text, style: AppTypography.body(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
