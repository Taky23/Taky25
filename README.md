# GTA Napló

Android app a GTA VI mellé. Két dologra jó:

- **Fotók:** lefotózod a TV-t, vagy betöltesz egy képet a galériából, felcímkézed (Helyszín, Autó, Titok, Vicces, Egyéb), és jegyzetet írsz mellé. A képek címkék szerint szűrhetők.
- **Játékidő:** egy gombnyomással indítod és állítod le a mérést. Ha bezárod az appot, a mérés akkor is megy tovább. Az app összesíti a napi és heti időt, megmutatja az utolsó 7 napot grafikonon, és ha beállítod, értesítést küld, amikor már túl régóta játszol egyhuzamban.

Minden adat csak a telefonodon tárolódik. Nincs fiók, nincs internet, nincs reklám.

## Letöltés és telepítés

1. Nyisd meg a telefonodon a repó **Releases** részét, és töltsd le a `GTA-Naplo.apk` fájlt.
2. Nyisd meg a letöltött fájlt. Ha a telefon rákérdez, engedélyezd az **ismeretlen forrásból származó alkalmazások telepítését** a böngésződnek vagy a fájlkezelőnek.
3. Telepítés után az app **GTA Napló** néven jelenik meg.

Az APK-t a GitHub Actions automatikusan elkészíti minden módosítás után (`.github/workflows/build.yml`).

## Fejlesztés

Kotlin + Jetpack Compose, minSdk 26 (Android 8.0), Gradle 8.9.

```
gradle assembleDebug
```
