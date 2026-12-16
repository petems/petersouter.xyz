+++
author = "Peter Souter"
categories = ["Tech"]
date = 2026-12-16T15:30:00Z
description = "Why OneNote kept reinstalling itself on a Windows 11 PC with Microsoft 365, and how the Office Deployment Tool finally got rid of it."
draft = true
slug = "removing-onenote-from-microsoft-365-for-good"
tags = ["Windows", "Microsoft 365", "OneNote", "PowerShell", "AI", "Claude Code"]
title = "Removing OneNote from Microsoft 365 for Good"
keywords = ["remove onenote windows 11", "onenote keeps coming back", "office deployment tool", "exclude onenote microsoft 365", "click-to-run excludedapps", "claude code"]
thumbnailImage = ""
coverImage = ""
+++

OneNote is a perfectly fine app. I just don't use it, and as far as I was concerned it was gone: Office's own settings said so. Yet there it was in my Start menu, like a cat you keep putting outside that's somehow already on the sofa when you get home.

So I handed the problem to an AI agent and asked it to work out what was going on. It turned out the answer was more interesting than "click uninstall harder".

<!--more-->

## The Setup

The PC in question is a Windows 11 Home machine (build 10.0.26300, 64-bit) running Microsoft 365 Family/Personal through Click-to-Run, on the Current Channel, version 16.0.20625.20232. It has 22 Office language packs installed, which will matter later. LibreOffice 26.2 lives on it too, but that wasn't touched.

I opened Claude Code in the Claude desktop app (I've written before about [using Claude Code skills for this blog]({{< relref "post/2026/04/april-update-gardens-grass-and-big-fish/index.md" >}})) and typed:

> Figure out how to remove onenote

That was it. The agent ran in a normal, non-admin PowerShell session, so anything it did at first was read-only.

## Where Is OneNote Actually Coming From?

The first thing worth knowing: OneNote doesn't appear as its own app in **Settings > Apps**. If you go looking for an uninstall button, you won't find one. That's because it isn't a separate install. It ships inside the Microsoft 365 Click-to-Run suite, alongside Word, Excel and friends, so as far as Windows is concerned there's only one thing to uninstall, and it's all of Office.

The agent ran seven read-only checks to confirm where it was coming from:

- **Store Version:** `Get-AppxPackage -Name *OneNote*` found nothing, so it wasn't the Microsoft Store edition.
- **Installed Programs:** The uninstall registry keys only listed the Microsoft 365 suite (one entry per language), with no separate OneNote entry.
- **winget:** `winget list --name OneNote` found no package.
- **Office Configuration:** `HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration` had `O365HomePremRetail.ExcludedApps = onedrive,teams,outlook,onenote`.
- **Program Files:** `ONENOTE.EXE`, `ONENOTEM.EXE` and `onenotecapture.exe` were all sitting in `C:\Program Files\Microsoft Office\root\Office16`.
- **File Dates:** `ONENOTE.EXE` and `WINWORD.EXE` had both been written at 11:07 that morning, at version 16.0.20625.20232.
- **Shortcuts:** `OneNote.lnk` was in the Start menu, and `Send to OneNote.lnk` was in my Startup folder.

That fourth one is the plot twist.

## The Root Cause: Office Already Knew

Office's own configuration already said to exclude OneNote. The registry was right there saying "no OneNote please". And yet the 11:07 update had cheerfully reinstalled `ONENOTE.EXE` alongside Word.

The explanation is that the `ExcludedApps` registry value only records what was requested. It gets applied when Office is reconfigured with Microsoft's [Office Deployment Tool](https://learn.microsoft.com/en-gb/microsoft-365-apps/deploy/overview-office-deployment-tool) (ODT), not by routine updates. The normal updater ignores it and puts OneNote back every time.

To be upfront: this was inferred from the evidence rather than proven. But the exclusion was set, and the OneNote binary was rewritten in the same minute as Word, which is pretty damning.

## The Fix: The Office Deployment Tool

My second prompt was even shorter:

> Do this for me

Here's what the agent did, in order.

### 1. Get the Tool From Microsoft

It read Microsoft's [ODT download page](https://www.microsoft.com/en-us/download/details.aspx?id=49117) and took the download link from there: `officedeploymenttool_20527-20150.exe`, hosted on `download.microsoft.com`. It saved the 3.3 MB file to `C:\ODT`.

### 2. Check the Signature Before Running Anything

Before running it, the agent checked it with `Get-AuthenticodeSignature`, which confirmed a valid signature from Microsoft Corporation. I like this habit a lot. An official page is a good start, but checking the signature costs one command.

### 3. Extract It

```powershell
C:\ODT\officedeploymenttool.exe /extract:C:\ODT /quiet
```

That produced `setup.exe` (also signature-checked, also valid) and a sample config.

### 4. Write the Config

This is the whole thing, saved as `C:\ODT\remove-onenote.xml`:

```xml
<Configuration>
  <Add OfficeClientEdition="64" Channel="Current">
    <Product ID="O365HomePremRetail">
      <Language ID="MatchInstalled" />
      <ExcludeApp ID="OneNote" />
      <ExcludeApp ID="Outlook" />
      <ExcludeApp ID="OneDrive" />
      <ExcludeApp ID="Teams" />
    </Product>
  </Add>
  <Display Level="Full" />
</Configuration>
```

`MatchInstalled` keeps all 22 languages as they are, so you don't have to list them by hand.

**The important bit:** notice Outlook, OneDrive and Teams are in there too. I'd already excluded those, and the config has to list *every* app you want left out, not just the new one. Leave them off and the tool will happily install them for you. Microsoft's [configuration options docs](https://learn.microsoft.com/en-us/microsoft-365-apps/deploy/office-deployment-tool-configuration-options) say that when your config covers all the installed languages, its `ExcludeApp` list replaces the old one, so whatever's missing from it is fair game.

So before you copy this, check your own `ExcludedApps` value in the registry and match it.

### 5. Close Office

The agent checked that no Word, Excel, PowerPoint or OneNote processes were running before going any further.

### 6. Run It as Admin

This is the one step that needs admin rights:

```powershell
Start-Process C:\ODT\setup.exe -ArgumentList '/configure','C:\ODT\remove-onenote.xml' -Verb RunAs -Wait
```

That popped up the Windows UAC prompt, which I approved. If you're already in an admin PowerShell window, the plain form works too:

```powershell
C:\ODT\setup.exe /configure C:\ODT\remove-onenote.xml
```

The installer ran for a little over 10 minutes. `ONENOTE.EXE` vanished a few minutes in, and the whole thing exited with code 0.

### 7. Tidy Up the Shortcuts

The installer had already removed the Start menu `OneNote.lnk`. The Startup one was still hanging about, so the agent deleted it:

```text
%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\Send to OneNote.lnk
```

## Did It Actually Work?

A final round of checks after the installer finished:

- No OneNote program files left (`ONENOTE.EXE`, `ONENOTEM.EXE`, `onenotecapture.exe`: 0 found)
- Word, Excel and PowerPoint all present
- Outlook still not installed, as before
- No OneNote shortcuts in any Start menu folder
- No Store version of OneNote
- `ExcludedApps` now reads `onenote,outlook,onedrive,teams`
- Still 22 language packs

Start to finish, it took about 30 minutes and two prompts.

## How to Undo It

If you change your mind, delete the `<ExcludeApp ID="OneNote" />` line from `remove-onenote.xml` and run the same command again. So it's worth keeping `C:\ODT` around, though you can always download it again if you'd rather clean up.

## Caveats

A few things I want to be honest about:

- **Your Notebooks Are Fine:** None of this touches your notebooks. They live in OneDrive or Documents and still open in OneNote on the web.
- **Not Yet Proven Against Updates:** I expect future updates to skip OneNote now, but no Office update has run since, so I haven't seen it yet. I'll update this post if it sneaks back in.
- **The XML Wasn't Checked Against the Docs at the Time:** It follows the ODT's usual format, and it worked, but nobody looked up Microsoft's documentation during the session.
- **There's a Lighter Option:** If all you want is for OneNote to stop appearing, delete the two shortcuts and leave it there. It stays installed but never starts or shows up in Start.

## Wrap-Up

My takeaways:

1. If an Office app keeps coming back, look at the Click-to-Run configuration first, not Settings > Apps.
2. When you reconfigure with the ODT, list every app you've already excluded, or you'll get them back too.
3. Check the signature of anything you download before running it, even from an official page.

And it was fun watching the agent work through it. "Figure out how to remove OneNote" sounds like a two-minute job, and the real answer was that Office had been ignoring its own settings. I didn't expect that one.
