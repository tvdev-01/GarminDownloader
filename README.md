# Garmin Downloader

Download your Garmin activity fit files from Garmin Connect.

## Images

![Key Dialog](./Images/key-dialog.png)
![Main Window](./Images/main-window.png)
![Save Dialog](./Images/save-dialog.png)

## Build / Registration

To build/register:
 -  clone repository
 -  open with Xcode
 -  add  the dependancy "fit-swift-sdk" (https://github.com/garmin/fit-swift-sdk.git)
 -  build
 -  run

You should generate a release build and copy to Applications.

## Usage

### First Run

On first run the application will prompt for a Garmin "Personal API Key".

To generate, log in to your Garmin account on Garmin Connect.
Open your profile settings and create a "Personal API Key".
Copy and paste your key into the application dialog.

Your key will be saved in your keychain.
You will not need to enter it again.

### Subsequent Runs

On subsequent runs, main window appears.
Select "Activity Type" and optionally set max and min distance and accent.
Press search to retrieve a list of matching activities.

Select activities you wish to save and press the "Save" button.
Select a download directory and select whether you want to save fit files as "Activities" or "Courses".

