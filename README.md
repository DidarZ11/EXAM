# NOVA

Учебный каталог товаров на Flutter для Android. На главной доступны подборка товаров и поиск. В каталоге можно выбрать категорию, открыть карточку, добавить товар в избранное и изменить количество в корзине. В профиле доступна смена темы.

Каталог включает 194 товара из 24 категорий [DummyJSON](https://dummyjson.com/docs/products). При запуске приложение показывает локальную копию из assets/catalog.json и обновляет знакомые товары через Retrofit и Dio. Фотографии в assets/products названы по ID. Цены учебные, для отображения в тенге используется фиксированный коэффициент 500. При ошибке API доступна повторная попытка в каталоге.

Язык и тема сохраняются на устройстве. Стрелка и системная кнопка возврата сначала сбрасывают фильтр каталога, затем возвращают на предыдущую вкладку.

## Аккаунты и сохранение

Вкладка «Профиль» открывает регистрацию и вход по почте. Гостевые товары остаются в памяти до входа или перезапуска, автоматического переноса в аккаунт нет. При включённой синхронизации корзина и избранное хранятся в `novaUsers/{uid}/cart/{productId}` и `novaUsers/{uid}/favorites/{productId}`. Выход закрывает подписки и очищает состояние интерфейса.

Для локальной проверки запустите Firebase CLI с JDK 21 или новее. Во втором терминале запустите проверки и приложение на Android-эмуляторе.

```powershell
firebase emulators:start --project demo-nova --only "auth,firestore"
```

```powershell
node tool/check_firestore.mjs
flutter run --dart-define=NOVA_EMULATORS=true
```

Локальная сборка использует отдельный экземпляр Firebase и адрес Android-эмулятора 10.0.2.2. При остановке Firebase Emulator Suite данные тестового сервера сбрасываются.

Обычная Android-сборка подключается к Firebase Authentication и Firestore проекта fluttterexam. Для отключения синхронизации используйте `flutter run --dart-define=NOVA_CLOUD_SYNC=false`. Для другого проекта перенесите только блок novaUsers, проверьте отсутствие пересекающихся разрешений и включите синхронизацию через `--dart-define=NOVA_CLOUD_SYNC=true`. В файле firestore.rules сохранён временный доступ вне novaUsers до 3 января 2027 года. Этот доступ не нужен для работы NOVA.

## Архитектура

- `lib/app` собирает зависимости и маршруты. StartupCubit управляет запуском Firebase.
- `lib/core` содержит настройки, клиент Dio и преобразование ошибок Firebase и HTTP в AppFailure.
- `lib/features/home` содержит оболочку с пятью вкладками. В `lib/features/catalog` находятся модель товара, репозитории, CatalogCubit и BasketCubit.
- `lib/features/auth` содержит форму, AuthCubit и репозиторий Firebase Authentication.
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
