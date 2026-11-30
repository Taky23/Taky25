# Taky25

Programok ebben a repóban:

| Program | Mire jó | Letöltés |
|---|---|---|
| **GTA Napló** (Android) | Fotónapló és játékidő-mérő a GTA VI mellé | [GTA-Naplo.apk](https://github.com/Taky23/Taky25/releases/download/latest/GTA-Naplo.apk) |
| **Képjavító** (Android) | Képek élesítése, zajszűrése, fény- és színjavítása AI nélkül, 2× nagyítással | [Kepjavito.apk](https://github.com/Taky23/Taky25/releases/download/kepjavito/Kepjavito.apk) |
| **3D Néző** (Android) | 3D modellek megnyitása: GLB, GLTF, FBX, OBJ, STL, DAE, 3DS, PLY, 3MF, USDZ és még sok más, offline | [3DNezo.apk](https://github.com/Taky23/Taky25/releases/download/3d-nezo/3DNezo.apk) |
| **Hot Pursuit** (FiveM-szerver) | Versenyzők vs. rendőrök, 5 perces körök a teljes térképen, saját arcade handlinggel | [frissites.zip](https://github.com/Taky23/Taky25/releases/download/fivem/frissites.zip) · [hotpursuit.zip](https://github.com/Taky23/Taky25/releases/download/fivem/hotpursuit.zip) · [Útmutató](fivem/UTMUTATO.md) |
| **Felirat Fordító** (Windows) | Angol játékfeliratok valós idejű magyar fordítása DeepL-lel, a játék módosítása nélkül | [FeliratFordito.exe](https://github.com/Taky23/Taky25/releases/download/felirat-fordito/FeliratFordito.exe) · [Útmutató](felirat-fordito/UTMUTATO.md) |

---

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
