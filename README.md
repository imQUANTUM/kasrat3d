# Kasrat 3D

iPhone app (iOS 18 ya naya) jisme 682 exercises 3D me hain. Swift aur SwiftUI me bana hai.

- **Explore**: naam, muscle ya equipment se dhoondo, favourites banao
- **3D view**: ghumao, zoom karo, ek muscle alag dekho, galti aur sahi form compare karo, slow motion
- **Workouts**: 5 ready plans, ya apna banao (sets, reps, rest)
- **Live workout**: set counter, weight, rest timer, beech me band karke baad me continue
- **Progress**: history, weekly streak, kaunsa body part kitna train hua

Sab data phone par hi rehta hai. App internet use nahi karti.

## Windows se iPhone par install karna

iPhone app sirf Mac par build hoti hai. Isliye GitHub ka cloud Mac use karte hain.

1. **Repo banao.** github.com par login karo, **New repository**, naam `kasrat3d`, **Public**, phir **Create**.
2. **Files daalo.** **uploading an existing file** par click karo. Is folder ke **andar ki saari cheezein** (`.github` folder bhi) drag karke daalo, phir **Commit changes**.
3. **Build dekho.** **Actions** tab me "Build iPhone app" apne aap chalta hai. Green tick ka wait karo.
4. **Download karo.** Us build ko kholo, neeche **Artifacts** me **Kasrat3D** par click karo. Zip ke andar `Kasrat3D.ipa` hai.
5. **Install karo.** PC par [Sideloadly](https://sideloadly.io) aur Apple ki website wale iTunes aur iCloud install karo (Microsoft Store wale nahi), iPhone ko cable se lagao, `.ipa` ko Sideloadly me daalo, apna Apple ID do aur **Start** dabao.
6. **Phone par allow karo.**
   - Settings > General > VPN & Device Management me apne Apple ID ko **Trust** karo.
   - Settings > Privacy & Security me **Developer Mode** on karo. Phone restart hoga.

Free Apple ID se app 7 din chalti hai. Uske baad step 5 dobara karo, app delete mat karna, warna history chali jayegi.

`.github` folder upload na ho to repo me **Add file > Create new file** karo, naam `.github/workflows/build-iphone-app.yml` likho aur us file ka content paste karo.

Build red ho jaye to us build ke page par "Errors" wali list copy karke Claude ko bhej do.

## Mac par

```sh
./setup.sh
open Kasrat3D.xcodeproj
```

Signing & Capabilities me apni Team chuno aur Run dabao.

## Folder me kya hai

| Jagah | Kaam |
| --- | --- |
| `Kasrat3D/Core` | search, workout, progress aur saving ka logic |
| `Kasrat3D/App` | app ka start aur data loading |
| `Kasrat3D/Views` | saari screens |
| `assets` | exercise ki choti pictures, equipment aur type |
| `vendor` | 3D exercises aur player, build ke time download hote hain |

## Licenses

3D exercises aur player: [talktofit-3d-exercises](https://github.com/cihataykas/talktofit-3d-exercises), MIT. Gym machines: [gym3d](https://github.com/devteamdrew/gym3d), MIT. Dono ke license text app me Settings > Licenses me hain, unhe mat hatana. TalktoFit ka naam aur logo license me shamil nahi hai, isliye app ka naam aur icon alag hai.

Ye medical advice nahi hai.
