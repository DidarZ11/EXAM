# NOVA

Учебный каталог товаров на Flutter для Android. Сейчас доступен стартовый экран с инициализацией Firebase и повторной попыткой при ошибке.

## Архитектура

- `lib/app` собирает зависимости и маршруты. StartupCubit управляет запуском Firebase.
- `lib/core` содержит настройки, клиент Dio и преобразование ошибок Firebase и HTTP в AppFailure.
- `lib/features` группирует экраны по функциям. Сейчас создан стартовый экран home.
- `lib/l10n` содержит переводы на русском, казахском и английском. После изменения ARB выполните `flutter gen-l10n`.

Для тестов SharedPreferences используется хранилище в памяти из shared_preferences_platform_interface. Клиент Dio и SharedPreferencesAsync создаются при первом обращении через RepositoryProvider.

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
