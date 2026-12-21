# Skills Academy

## Get your APK (no computer software needed)
1. Create a free account at github.com and a new repository.
2. Upload these files, keeping the same folders. If `.github` does not upload,
   use "Add file > Create new file", name it `.github/workflows/build.yml`
   and paste the contents.
3. Open the Actions tab, choose "Build APK", and wait for the green tick.
4. Open that run, download `skills-academy-apk`, unzip it and install the APK.

## Add your courses
Edit `assets/courses.json`. Replace PASTE_YOUTUBE_LINK with real links.
`answers` counts options from 0; list more than one for multiple answers.
Saving the file starts a new build.

## Note
This is a test build. Each build is signed with a new temporary key, so
uninstall the old app before installing a new one (progress is lost).
Set up a permanent signing key before sharing with learners.
