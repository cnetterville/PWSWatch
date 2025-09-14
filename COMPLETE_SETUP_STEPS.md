# Complete iOS Companion App Setup

**Current Status:** Your project only has the Watch App target. We need to add the iOS app and shared framework targets.

## What We're Going to Do

1. ✅ **Your Watch app** - Already exists
2. ➕ **Add Shared Framework** - For common code between iOS and Watch
3. ➕ **Add iOS App** - The companion app for configuration
4. 🔗 **Link everything together** - So they can share data

---

## Step-by-Step Instructions

### Step 1: Add the Shared Framework Target

1. **Open Xcode and your PWSWatch project**

2. **In Project Navigator, RIGHT-CLICK on "PWSWatch" (the blue project icon at the very top)**

3. **Select "Add Target..."**

4. **In the template chooser:**
   - Click **"iOS"** tab at the top
   - Select **"Framework"** 
   - Click **"Next"**

5. **Fill out the framework details:**
   - Product Name: `PWSWatchShared`
   - Language: `Swift`
   - Bundle Identifier: `com.yourcompany.pwswatch.shared` *(replace yourcompany with your actual domain)*
   - Leave everything else default
   - Click **"Finish"**

### Step 2: Add the iOS App Target

1. **RIGHT-CLICK on "PWSWatch" project again**

2. **Select "Add Target..."**

3. **In the template chooser:**
   - Make sure **"iOS"** tab is selected
   - Select **"App"**
   - Click **"Next"**

4. **Fill out the app details:**
   - Product Name: `PWSWatch iOS App`
   - Interface: `SwiftUI`
   - Language: `Swift`
   - Bundle Identifier: `com.yourcompany.pwswatch.ios` *(use the same prefix as above)*
   - Use Core Data: **UNCHECKED**
   - Include Tests: **UNCHECKED** (we don't need them)
   - Click **"Finish"**

### Step 3: Move Our Files to the Right Targets

#### 3.1 Add Shared Files to Framework

1. **In Project Navigator, select ALL files in the "Shared/" folder**
   - ConfigurableLocation.swift
   - WeatherData.swift  
   - ConfigurationManager.swift

2. **In the File Inspector (right sidebar), look for "Target Membership"**

3. **For each file, make sure ONLY `PWSWatchShared` is checked:**
   - ✅ `PWSWatchShared`
   - ❌ Everything else should be unchecked

#### 3.2 Add iOS App Files to iOS Target  

1. **Select ALL files in the "PWSWatch iOS App/" folder**

2. **In File Inspector, set Target Membership to:**
   - ✅ `PWSWatch iOS App`
   - ❌ Everything else unchecked

#### 3.3 Remove Auto-Generated iOS Files

Xcode created some default files we don't need:

1. **Delete these files** (they'll conflict with our custom ones):
   - `PWSWatch iOS App/ContentView.swift` (the auto-generated one)
   - `PWSWatch iOS App/PWSWatch_iOS_AppApp.swift` (note the different naming)

2. **Keep our custom files:**
   - Our `ContentView.swift`
   - Our `PWSWatchiOSApp.swift`
   - All the Views/ and Services/ folders

### Step 4: Link the Framework to Both Apps

#### 4.1 Link to Watch App

1. **Select the project "PWSWatch" in navigator**
2. **Select `PWSWatch Watch App` target from the list**
3. **Go to "Build Phases" tab**
4. **Expand "Link Binary With Libraries"**
5. **Click the "+" button**
6. **Find and select `PWSWatchShared.framework`**
7. **Click "Add"**

#### 4.2 Link to iOS App

1. **Select `PWSWatch iOS App` target**
2. **Go to "Build Phases" tab** 
3. **Expand "Link Binary With Libraries"**
4. **Click the "+" button**
5. **Select `PWSWatchShared.framework`**
6. **Click "Add"**

### Step 5: Add Imports to Code Files

We need to import the shared framework in files that use it:

#### 5.1 Update Watch App Files

**Add this import to the top of:**

`PWSWatch Watch App/Models/Location.swift`: