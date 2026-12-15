# ChatAI

تطبيق مساعد ذكي عربي يعمل على Android باستخدام Flutter.

## الميزات
- واجهة عربية RTL بتصميم داكن.
- إرسال واستقبال الرسائل من خدمة المساعد عبر HTTPS.
- إدخال صوتي عربي عبر خدمة التعرف على الكلام في الجهاز.
- قراءة ردود المساعد بصوت الجهاز.
- وضع محادثة صوتية مبسط (تحدث ثم إرسال ثم قراءة الرد).

## عنوان الخدمة
`https://chatbot.mohsenmosen213.workers.dev/`

## ملاحظة تكامل API
يرسل التطبيق POST إلى العنوان أعلاه مع JSON يحتوي على:
- `message`: نص المستخدم
- `prompt`: نسخة من نص المستخدم
- `history`: سجل المحادثة بصيغة role/content

ويتعرف على الردود النصية أو JSON التي تحتوي على أحد الحقول: reply, response, answer, message, text, output, content أو تنسيقات choices/candidates الشائعة. إذا كانت خدمة Worker تتطلب مسارًا أو أسماء حقول مختلفة، يلزم تعديلها وفق عقد API الفعلي.

## بناء APK
من GitHub افتح Actions ثم Build ChatAI APK. بعد نجاح البناء نزّل artifact باسم `chatai-android-apk`.
