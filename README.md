# NOVA

Учебный каталог товаров на Flutter для Android. На этапе настройки доступен стартовый экран с инициализацией Firebase.

## Запуск

Проверенное окружение — Flutter 3.50.4, Dart 3.14.4, Android SDK и NDK 28.2.13676358.
Для генерации локальной конфигурации нужны Firebase CLI, FlutterFire CLI и доступ к проекту.

В PowerShell для сборки только под Android без создания символьных ссылок Windows выполните в корне проекта

```powershell
$env:FLUTTER_WINDOWS = 'false'
flutter pub get
firebase login
flutterfire configure --project=fluttterexam --platforms=android --android-package-name=com.example.examflutter
flutter analyze
flutter test
flutter run
```

Файлы android/app/google-services.json и lib/firebase_options.dart создаются локально. Для нового Firebase-проекта замените идентификатор проекта в команде настройки.
