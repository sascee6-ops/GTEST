# GTEST

## Gacha Life 2 mod (PC)

`GL2_Mod_PC/` — розпакований пакет гри (Adobe AIR): `GL2.exe` + `GL2.swf`
(84 МБ, з уже вшитим модом `gl2-svg-mod`) + джерела мода `mod-src/`.

## Скріншот стартового екрана (GitHub Actions)

Workflow [`.github/workflows/start-screen.yml`](.github/workflows/start-screen.yml)
при кожному push:

1. запускає `GL2_Mod_PC/GL2.exe` на windows-runner;
2. чекає появи вікна гри та робить серію скріншотів (+20с, +45с, +75с, +110с);
3. **надсилає** результати двома способами:
   - артефакт `start-screen` (усі знімки + `capture.log`) у вкладці
     Actions → відповідний запуск → Artifacts;
   - комітом у репозиторій: [`screenshots/start-screen.png`](screenshots/start-screen.png).

Ручний запуск: **Actions → Start screen screenshot → Run workflow**.
