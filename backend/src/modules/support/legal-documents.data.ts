export const CURRENT_TERMS_VERSION = 'v1.0';
export const CURRENT_PRIVACY_VERSION = 'v1.0';
export const LEGAL_EFFECTIVE_DATE = '2026-12-15T00:00:00.000Z';

export interface BuiltInLegalDocument {
  type: 'terms' | 'privacy';
  slug: string;
  version: string;
  updatedAt: string;
  titleAr: string;
  titleEn: string;
  bodyAr: string;
  bodyEn: string;
}

export function buildDefaultTermsDocument(
  supportEmail: string,
  supportPhone: string,
): BuiltInLegalDocument {
  const email = supportEmail || 'support@dealone.app';
  const phone = supportPhone || '+20 100 000 0000';

  return {
    type: 'terms',
    slug: 'terms-and-conditions',
    version: CURRENT_TERMS_VERSION,
    updatedAt: LEGAL_EFFECTIVE_DATE,
    titleAr: 'الشروط والأحكام',
    titleEn: 'Terms & Conditions',
    bodyAr: `## 1. الغرض من التطبيق ونطاق المنصة
منصة ديل ون (Deal One) هي منصة سوق إلكتروني وإعلانات تجارية تتيح للمستخدمين (المشترين والبائعين) استكشاف المنتجات والخدمات والعقارات والمركبات والتواصل المباشر لإتمام الصفقات. تعمل ديل ون كوسيط تقني لتوفير بيئة عرض وتواصل آمنة، وليست طرفاً مباشراً في عقود البيع أو الشراء بين المستخدمين ما لم يُنص صراحةً على خلاف ذلك.

## 2. تسجيل الحساب والتحقق من الهوية
لإنشاء حساب على ديل ون، يجب تقديم اسم عرض حقيقي وغير مضلل، ورقم هاتف صالح يتم التحقق من ملكيته عبر رمز تحقق (OTP)، وبريد إلكتروني صالح عند الحاجة. يلتزم المستخدم بتحديث بياناته والحفاظ على سرية وسائل الدخول. لا يجوز إنشاء حسابات مكررة باستخدام نفس رقم الهاتف أو انتحال هوية أي شخص أو جهة أخرى.

## 3. مسؤوليات المستخدم
يتحمل المستخدم المسؤولية الكاملة عن جميع الأنشطة التي تتم من خلال حسابه، وعن دقة وصحة البيانات التي يقدمها. يلتزم المستخدم باستخدام التطبيق بما يتوافق مع القوانين المعمول بها والآداب العامة، وعدم محاولة تعطيل المنصة أو تجاوز إجراءات الحماية أو جمع بيانات المستخدمين الآخرين دون تصريح.

## 4. مسؤوليات المشترين والبائعين
يلتزم البائع بتقديم وصف دقيق وصادق للسلعة أو الخدمة أو العقار، وتوضيح السعر والحالة والشروط بشفافية، وامتلاك الصلاحية القانونية للعرض والبيع. ويلتزم المشتري بمراجعة تفاصيل الإعلان ومعاينة السلعة أو الخدمة والتحقق من شروط الصفقة قبل الدفع أو التعاقد.

## 5. قواعد الإعلانات في السوق
يجب أن تكون جميع الإعلانات واضحة، ومصنفة في القسم الصحيح، ومرفقة بصور حقيقية ومطابقة للواقع. يُحظر نشر إعلانات مكررة بشكل مزعج، أو إعلانات مضللة، أو أسعار وهمية، أو محتوى ينتهك حقوق الغير.

## 6. الأنشطة المحظورة
يُحظر تماماً استخدام ديل ون في عرض أو تداول السلع أو الخدمات غير المشروعة، أو المقلدة، أو المسروقة، أو الخطرة، أو أي محتوى ينطوي على تحريض أو إساءة أو انتهاك للخصوصية أو خرق للقوانين المحلية والدولية.

## 7. الاحتيال وسوء الاستخدام
تتبع ديل ون سياسة عدم التسامح مطلقاً مع الاحتيال أو التلاعب أو التصيد أو إرسال رسائل مزعجة (Spam) أو استغلال الثغرات التقنية. يحق للمنصة اتخاذ إجراءات فورية لحماية المستخدمين، بما في ذلك تجميد الحسابات وإبلاغ الجهات المختصة عند الاقتضاء.

## 8. ملكية المحتوى
يحتفظ المستخدم بملكية المحتوى الذي ينشره (مثل النصوص والصور وتفاصيل الإعلانات). وبنشر المحتوى على ديل ون، يمنح المستخدم المنصة ترخيصاً غير حصري وقابلاً للإلغاء عند حذف المحتوى، لاستضافة وعرض وتنسيق هذا المحتوى داخل التطبيق وخدمات المنصة لتشغيل الخدمة وتحسينها.

## 9. الملكية الفكرية
جميع حقوق الملكية الفكرية الخاصة بتطبيق ديل ون، بما في ذلك الاسم التجاري والشعار والتصميم والبرمجيات وواجهات الاستخدام، مملوكة لمنصة ديل ون أو مرخصة لها. يُحظر نسخ أو إعادة استخدام أو توزيع أي جزء من المنصة دون إذن كتابي مسبق.

## 10. المراجعة والإشراف وإزالة المحتوى
تحتفظ ديل ون بالحق في مراجعة أو تعديل أو إخفاء أو إزالة أي إعلان أو محتوى يخالف هذه الشروط أو سياسات المجتمع أو يُبلغ عنه من قبل المستخدمين، وذلك دون إشعار مسبق متى اقتضت حماية المنصة أو المستخدمين ذلك.

## 11. تعليق الحساب وإغلاقه
يحق لمنصة ديل ون تعليق الحساب مؤقتاً أو إيقافه نهائياً في حال مخالفة الشروط والأحكام، أو الاشتباه في نشاط احتيالي، أو تكرار البلاغات الموثقة. كما يحق للمستخدم طلب إغلاق وحذف حسابه في أي وقت عبر إعدادات الحساب أو التواصل مع الدعم.

## 12. تحديد المسؤولية
تُقدم خدمات ديل ون «كما هي» و«حسب التوفر». لا تتحمل ديل ون المسؤولية عن أي خسائر مباشرة أو غير مباشرة ناتجة عن التعاملات بين المشترين والبائعين، أو عن جودة السلع والخدمات المعروضة، أو عن انقطاع الخدمة لأسباب تقنية خارجة عن السيطرة، وذلك في الحدود التي يسمح بها القانون.

## 13. تسوية النزاعات
في حال نشوء أي نزاع بين المستخدم والمنصة، يُسعى أولاً إلى حله ودياً عبر قنوات الدعم الرسمية. وفي حال تعذر الحل الودي، يخضع النزاع للقوانين المعمول بها وللجهات القضائية المختصة.

## 14. التعديلات على الشروط والأحكام
قد تقوم ديل ون بتحديث هذه الشروط من وقت لآخر لتعكس التطورات التشغيلية أو القانونية. سيتم إشعار المستخدمين بأي تغييرات جوهرية وتحديث رقم الإصدار وتاريخ السريان، وقد يُطلب إعادة الموافقة للاستمرار في استخدام بعض الميزات.

## 15. بيانات التواصل
لأي استفسارات أو بلاغات تتعلق بهذه الشروط والأحكام، يرجى التواصل مع فريق دعم ديل ون عبر:
- البريد الإلكتروني: ${email}
- الهاتف: ${phone}`,
    bodyEn: `## 1. Application Purpose & Platform Scope
Deal One is an online marketplace and classifieds platform that enables users (buyers and sellers) to discover products, services, real estate, and vehicles, and communicate directly to complete transactions. Deal One operates as a technical intermediary providing listing and communication tools and is not a direct party to sale or purchase contracts between users unless explicitly stated otherwise.

## 2. Account Registration & Identity Verification
To create a Deal One account, you must provide a real, non-misleading display name, a valid phone number verified via one-time passcode (OTP), and a valid email address where required. You are responsible for keeping your account details accurate and your access credentials confidential. Duplicate accounts using the same phone number or impersonating another person or entity are strictly prohibited.

## 3. User Responsibilities
You are fully responsible for all activity occurring under your account and for the accuracy of information you submit. You agree to use Deal One in compliance with applicable laws and community standards, and not to disrupt the platform, bypass security controls, or scrape other users' data without authorization.

## 4. Buyer & Seller Responsibilities
Sellers must provide accurate, honest descriptions of items, services, or properties, state prices and conditions transparently, and hold the legal right to list and sell them. Buyers are responsible for reviewing listing details, inspecting items or services, and verifying transaction terms before payment or commitment.

## 5. Marketplace Listing Rules
All listings must be clear, placed in the appropriate category, and accompanied by genuine, accurate photos. Spamming duplicate listings, misleading descriptions, fake pricing, or content infringing third-party rights is prohibited.

## 6. Prohibited Activities
You may not use Deal One to list, trade, or promote illegal, counterfeit, stolen, or hazardous goods or services, or any content involving harassment, abuse, privacy violations, or breaches of applicable local or international laws.

## 7. Fraud & Abuse
Deal One enforces a zero-tolerance policy against fraud, manipulation, phishing, spam, or exploitation of technical vulnerabilities. We reserve the right to take immediate protective action, including account suspension and reporting to relevant authorities where appropriate.

## 8. Content Ownership
You retain ownership of the content you publish (such as text, images, and listing details). By posting content on Deal One, you grant Deal One a non-exclusive license—revocable upon content deletion—to host, display, and format that content within the application and platform services to operate and improve the service.

## 9. Intellectual Property
All intellectual property rights in the Deal One application, including its brand name, logo, design, software, and user interfaces, are owned by or licensed to Deal One. You may not copy, reuse, or distribute any part of the platform without prior written permission.

## 10. Moderation & Content Removal
Deal One reserves the right to review, edit, hide, or remove any listing or content that violates these Terms, community guidelines, or verified user reports, without prior notice when necessary to protect the platform or its users.

## 11. Account Suspension & Termination
Deal One may temporarily suspend or permanently terminate accounts for violating these Terms, suspected fraudulent activity, or repeated substantiated reports. Users may also request account closure and deletion at any time through account settings or by contacting support.

## 12. Limitation of Liability
Deal One services are provided "as is" and "as available." To the maximum extent permitted by law, Deal One is not liable for direct or indirect losses arising from transactions between buyers and sellers, the quality or safety of listed goods or services, or service interruptions caused by technical factors beyond our reasonable control.

## 13. Dispute Resolution
Any dispute between a user and Deal One should first be addressed amicably through our official support channels. If an amicable resolution cannot be reached, the dispute shall be governed by applicable law and resolved before the competent judicial authorities.

## 14. Changes to These Terms
Deal One may update these Terms from time to time to reflect operational or legal changes. Material updates will be communicated with an updated version number and effective date, and renewed consent may be required to continue using certain features.

## 15. Contact Details
For questions or reports regarding these Terms & Conditions, please contact Deal One Support:
- Email: ${email}
- Phone: ${phone}`,
  };
}

export function buildDefaultPrivacyDocument(
  supportEmail: string,
  supportPhone: string,
): BuiltInLegalDocument {
  const email = supportEmail || 'support@dealone.app';
  const phone = supportPhone || '+20 100 000 0000';

  return {
    type: 'privacy',
    slug: 'privacy-policy',
    version: CURRENT_PRIVACY_VERSION,
    updatedAt: LEGAL_EFFECTIVE_DATE,
    titleAr: 'سياسة الخصوصية',
    titleEn: 'Privacy Policy',
    bodyAr: `## 1. المعلومات التي نجمعها
نجمع فقط البيانات اللازمة لتشغيل حسابك وتقديم خدمات سوق ديل ون بأمان، وتشمل بيانات الحساب والتواصل وبيانات الجلسات والأجهزة والتشخيصات التقنية.

## 2. معلومات رقم الهاتف والبريد الإلكتروني
نجمع رقم هاتفك بصيغته القياسية (E.164) للتحقق من ملكيته عبر رمز التحقق (OTP) وتأمين الدخول ومنع الحسابات المكررة. وعند تقديم بريد إلكتروني، نستخدمه للتحقق من البريد وإشعارات الحساب والأمان، ولا نعدّه موثقاً إلا بعد إتمام التحقق الفعلي.

## 3. معرفات مزودي المصادقة
عند استخدام تسجيل الدخول عبر Google أو Apple، نحصل على معرف المستخدم الفريد لدى المزود (Provider Subject) وعنوان البريد الإلكتروني (بما في ذلك عناوين البريد المخفي Private Relay من Apple إن وجدت) للتحقق من هويتك بأمان دون دمج تلقائي غير مصرح به مع حسابات أخرى.

## 4. معلومات الملف الشخصي
نخزن اسم العرض الذي تقدمه وصورة الملف الشخصي وتفضيلات اللغة والمظهر وحالة التحقق من البائع عند التقديم، لعرضها في تجربتك داخل المنصة.

## 5. معلومات الجهاز والجلسات
تحتفظ ديل ون بسجلات جلسات المصادقة اللازمة (مثل معرف الجلسة ورمز التحديث المشفر ومعلومات الجهاز وعنوان IP ووقت آخر نشاط) لإبقاء حسابك مسجل الدخول بأمان، وإدارة أجهزتك النشطة، واكتشاف أي استخدام غير مصرح به، وحماية حسابك. كما نستخدم رموز الإشعارات (FCM) لإرسال التنبيهات المهمة.

## 6. التشخيصات التقنية
نجمع سجلات أخطاء تقنية وبيانات أداء أساسية ومجهولة الهوية قدر الإمكان لاكتشاف الأعطال وتحسين استقرار وسرعة التطبيق.

## 7. أغراض معالجة البيانات
نستخدم بياناتك لإنشاء الحساب وتوثيقه، وتمكين نشر الإعلانات والتواصل بين المشترين والبائعين، ومنع الاحتيال وسوء الاستخدام، والامتثال للالتزامات القانونية، وتقديم الدعم الفني.

## 8. التخزين والاحتفاظ بالبيانات
نحتفظ ببياناتك الشخصية فقط للمدة اللازمة لتقديم الخدمة والوفاء بالمتطلبات القانونية والأمنية. لا نحتفظ بكلمات المرور بصيغة نصية أبداً (تُخزن فقط بصيغة تجزئة مشفرة آمنة عند تفعيلها)، ولا نحتفظ بجميع بياناتك بشكل دائم؛ إذ يتم حذف أو إخفاء هوية البيانات وفق سياسات الاحتفاظ وعند حذف الحساب.

## 9. معالجو البيانات من الأطراف الثالثة
قد نستعين بمزودي خدمات تقنيين موثوقين (مثل الاستضافة السحابية، وقواعد البيانات، وخدمات البريد الإلكتروني، والإشعارات) لمعالجة البيانات نيابةً عنا وفق التزامات صارمة بالسرية وأمن المعلومات.

## 10. المصادقة عبر Google و Apple
عند اختيارك المصادقة عبر Google أو Apple، يتحقق خادم ديل ون من رموز المصادقة الصادرة مباشرة من تلك الجهات لضمان صحتها، وتخضع عملية المصادقة أيضاً لسياسات الخصوصية الخاصة بكل مزود.

## 11. إرسال رموز التحقق عبر واتساب (WhatsApp OTP)
لإرسال رموز التحقق المؤقتة (OTP)، يتم تمرير رقم هاتفك ورمز التحقق عبر مزود خدمة رسائل واتساب المعتمد لدينا فقط لغرض تسليم الرمز وتأمين عملية الدخول أو التسجيل.

## 12. أمن البيانات
نطبق ضوابط أمنية تقنية وتنظيمية لحماية بياناتك، تشمل التشفير أثناء النقل (TLS)، وتجزئة رموز التحقق ورموز التحديث، والحد من معدل المحاولات (Rate Limiting)، وسجلات تدقيق أمنية، وصلاحيات وصول مقيدة.

## 13. مشاركة البيانات
لا نبيع بياناتك الشخصية لأي طرف ثالث. لا نشارك بياناتك إلا في الحدود اللازمة لتشغيل الخدمة (مثل عرض معلومات التواصل التي تختار إظهارها في إعلاناتك)، أو مع معالجي البيانات المعتمدين، أو امتثالاً لطلب قانوني ملزم.

## 14. حذف الحساب
يمكنك طلب حذف حسابك في أي وقت من خلال إعدادات الحساب والخصوصية داخل التطبيق أو عبر التواصل مع الدعم. عند تأكيد الحذف، يتم إنهاء جلساتك النشطة ومعالجة حذف أو إخفاء هوية بياناتك الشخصية وفق المتطلبات القانونية.

## 15. حقوق الخصوصية الخاصة بك
يحق لك الاطلاع على بياناتك الشخصية وتصحيحها، وإدارة جلساتك وأجهزتك النشطة، وسحب موافقتك على الإشعارات الاختيارية، وطلب حذف حسابك.

## 16. بيانات التواصل
لأي استفسار أو طلب يتعلق بالخصوصية وحماية البيانات، يرجى التواصل معنا عبر:
- البريد الإلكتروني: ${email}
- الهاتف: ${phone}`,
    bodyEn: `## 1. Information We Collect
We collect only the information necessary to operate your account and deliver Deal One marketplace services safely, including account and contact details, authentication session and device records, and basic technical diagnostics.

## 2. Phone Number & Email Information
We collect your normalized phone number (E.164 format) to verify ownership via one-time passcode (OTP), secure sign-in, and prevent duplicate accounts. When an email address is provided, we use it for email verification and account or security notifications; an email address is never treated as verified until real verification succeeds.

## 3. Authentication Provider Identifiers
When you sign in with Google or Apple, we receive your unique provider identifier (Provider Subject) and provider email address (including Apple Private Relay addresses where applicable) to authenticate you securely without unauthorized automatic account merging.

## 4. Profile Information
We store your user-provided display name, profile photo, language and theme preferences, and seller verification status (if you apply to sell) to personalize your experience on the platform.

## 5. Device & Session Information
Deal One maintains necessary authentication session records (such as session identifiers, hashed refresh tokens, device information, IP address, and last-active timestamps) to keep your account signed in, let you manage active devices, detect unauthorized access, and protect your account. We also store push notification tokens (FCM) to deliver important alerts.

## 6. Technical Diagnostics
We collect essential error logs and performance diagnostics—minimized and anonymized where possible—to diagnose crashes and improve application reliability and speed.

## 7. Data Processing Purposes
We process your data to create and verify accounts, enable marketplace listings and buyer-seller communication, prevent fraud and abuse, comply with legal obligations, and provide customer support.

## 8. Storage & Retention
We retain personal data only for as long as needed to provide the service and meet legal or security obligations. Passwords are never stored in plain text (only securely hashed when enabled), and we do not store all user information permanently; data is deleted or anonymized according to retention schedules and upon account deletion.

## 9. Third-Party Processors
We may engage trusted technical service providers (such as cloud hosting, databases, email delivery, and push notification services) to process data on our behalf under strict confidentiality and security obligations.

## 10. Google & Apple Authentication
When you choose Google or Apple sign-in, the Deal One backend independently validates identity tokens issued by those providers. Your use of those providers is also subject to their respective privacy policies.

## 11. WhatsApp OTP Delivery
To deliver one-time verification codes (OTP), your phone number and verification code are transmitted through our authorized WhatsApp messaging provider solely for delivering the code and securing sign-in or registration.

## 12. Data Security
We implement technical and organizational safeguards to protect your data, including encryption in transit (TLS), cryptographic hashing of OTPs and refresh tokens, rate limiting, security audit logging, and strict access controls.

## 13. Data Sharing
We do not sell your personal data to third parties. We share data only as necessary to operate the service (such as contact details you choose to display on listings), with authorized technical processors, or when required by valid legal process.

## 14. Account Deletion
You may request deletion of your account at any time via Account & Privacy Settings in the app or by contacting support. Upon confirmation, your active sessions are revoked and your personal data is deleted or anonymized subject to applicable legal requirements.

## 15. Your Privacy Rights
You have the right to access and correct your personal data, review and revoke active sessions and devices, manage optional notification preferences, and request account deletion.

## 16. Contact Details
For any privacy or data protection inquiries, please contact us:
- Email: ${email}
- Phone: ${phone}`,
  };
}
