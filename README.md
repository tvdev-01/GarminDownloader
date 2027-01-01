# Garmin Downloader

Download your Garmin activity fit files from Garmin Connect.

## Build / Registration

To build/register:
 -  clone repository
 -  open with Xcode
 -  add  the dependancy "fit-swift-sdk" (https://github.com/garmin/fit-swift-sdk.git)
 -  build
 -  run

You should generate a release build and copy to Applications.

After your final (release) build—and before running the app—delete the GarminDowloader entry from Keychain Access to stop repeated login prompts.
NB: Copy the key value first, or you'll have to regenerate a new one.

## Usage

### First Run

On first run the application will prompt for your Garmin "Personal API Key".
![Key Dialog](./Images/key-dialog.png)
To generate, log in to your Garmin account on Garmin Connect.
Open your profile settings and create a "Personal API Key".
Copy and paste your key into the application dialog.

Your key will be saved in your keychain.
You will not need to enter it again.

### Subsequent Runs

On subsequent runs, "Main Window" appears.

Select an "Activity Type" and optionally set max and min dates, distance and ascent.
Press search to retrieve a list of matching activities.
![Main Window](./Images/main-window.png)
Select activities you wish to save and press the "Save..." button. The "Save Activities" dialog will appear.
![Save Dialog](./Images/save-dialog.png)
Select a download directory and whether you want to save fit files as "Activities" or "Courses".

Finally press "Save"

### Updating Your Personal API Key

Pressing the "Key" button (top right of main window) allows you to change the stored "Personal API Key" in your keychain. Garmin "Personal API Keys" are valid for up to one year after which they must be regenerated.
