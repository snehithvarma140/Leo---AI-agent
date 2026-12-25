# Copyright (C) 2026 priyanshusta (ZEHEN).
# Selected command-planning and app-discovery functions from
# https://github.com/priyanshusta/ZEHEN/tree/899b060b698ad9f41f1f075b1bf82a5fb5b2648f
# GNU AGPL-3.0-only; see third_party/ZEHEN/LICENSE.
# Leo adaptation: original parser runs independently of HUD, camera, AI downloads,
# and shell execution. The caller validates all returned actions.
import os,sys,re,json,time,urllib.parse,subprocess,unicodedata,difflib
def installed_apps():
    """Everything in the Start menu (desktop + Store apps): [(name, app_id)]."""
    if sys.platform != "win32":
        return []
    ps = "[Console]::OutputEncoding=[Text.Encoding]::UTF8; Get-StartApps | ConvertTo-Json -Compress"
    out = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, encoding="utf-8",
                         timeout=60, creationflags=0x08000000).stdout  # CREATE_NO_WINDOW: no console flash
    apps = json.loads(out or "[]")
    apps = [apps] if isinstance(apps, dict) else apps
    return [(a["Name"].strip(), a["AppID"]) for a in apps
            if isinstance(a, dict) and a.get("Name") and a.get("AppID") and not a["AppID"].startswith("http")]

def launch(app_id):
    os.startfile("shell:AppsFolder\\" + app_id)

def fold(s):
    """Lowercase with accents stripped ('Paramètres' -> 'parametres', 'Caméra' -> 'camera')."""
    return "".join(c for c in unicodedata.normalize("NFKD", s.lower().strip()) if not unicodedata.combining(c))

def search_apps(apps, query, n=5):
    """Best app matches for handwritten text. Fuzzy and accent-insensitive: 'spotlfy' -> Spotify,
    'parametres' -> Paramètres."""
    q = fold(query)
    if not q:
        return []
    score = lambda name: (2 if (f := fold(name)).startswith(q) else 1.5 if q in f
                          else difflib.SequenceMatcher(None, q, f[:len(q) + 2]).ratio())
    ranked = sorted(apps, key=lambda a: -score(a[0]))
    return [a for a in ranked if score(a[0]) >= 0.75][:n]

QUICK_KEYS = {"go back": "alt+left", "back": "alt+left", "go forward": "alt+right", "forward": "alt+right",
              "refresh": "f5", "reload": "f5", "new tab": "ctrl+t", "open new tab": "ctrl+t", "close tab": "ctrl+w",
              "next tab": "ctrl+tab", "previous tab": "ctrl+shift+tab", "copy": "ctrl+c", "paste": "ctrl+v",
              "cut": "ctrl+x", "undo": "ctrl+z", "redo": "ctrl+y", "select all": "ctrl+a", "save": "ctrl+s",
              "save it": "ctrl+s", "find": "ctrl+f", "enter": "enter", "press enter": "enter", "escape": "esc",
              "cancel": "esc", "press escape": "esc", "tab": "tab", "delete": "delete", "backspace": "backspace",
              "page down": "pagedown", "page up": "pageup", "full screen": "f11", "fullscreen": "f11",
              "switch window": "alt+tab", "switch app": "alt+tab", "show desktop": "win+d", "task view": "win+tab",
              "screenshot": "win+shift+s", "take a screenshot": "win+shift+s", "mute": "volumemute",
              "unmute": "volumemute", "mute it": "volumemute",
              "snap left": "win+left", "snap right": "win+right", "snap up": "win+up", "snap down": "win+down",
              "tile left": "win+left", "tile right": "win+right",
              "lock pc": "win+l", "lock screen": "win+l", "lock computer": "win+l",
              "task manager": "ctrl+shift+esc", "open task manager": "ctrl+shift+esc",
              "file explorer": "win+e", "open file explorer": "win+e",
              "settings": "win+i", "open settings": "win+i", "windows settings": "win+i"}

QUICK_WORDS = {"play": "playpause", "pause": "playpause", "resume": "playpause", "play pause": "playpause",
               "pause music": "playpause", "play music": "playpause", "stop music": "playpause",
               "pause it": "playpause", "play it": "playpause", "next song": "nexttrack", "next track": "nexttrack",
               "skip": "nexttrack", "skip song": "nexttrack", "next": "nexttrack", "previous song": "prevtrack",
               "previous track": "prevtrack", "last song": "prevtrack", "previous": "prevtrack"}

QUICK_HEARD = {"scrawl": "scroll", "scrolling": "scroll", "scrolled": "scroll", "scrolls": "scroll", "clicks": "click",
               "clicked": "click", "clique": "click", "klick": "click", "clic": "click", "quick": "click", "opened": "open",
               "opening": "open", "opens": "open"}

SPLIT_WORDS = [("you tube", "youtube"), ("g mail", "gmail"), ("face book", "facebook"), ("insta gram", "instagram"),
               ("git hub", "github"), ("chat gpt", "chatgpt"), ("net flix", "netflix"), ("link din", "linkedin"),
               ("what's app", "whatsapp"), ("whats app", "whatsapp"), ("note pad", "notepad")]

QUICK_PHRASES = [*QUICK_KEYS, *QUICK_WORDS, "scroll down", "scroll up", "scroll down a lot", "scroll up a lot", "click",
                 "double click", "right click", "zoom in", "zoom out", "volume up", "volume down", "close window",
                 "minimize", "maximize", "battery", "battery level", "ram usage", "memory usage",
                 "read clipboard", "what app is this", "network status", "timer status", "cancel timer", "open latest download"]

SITES = {"youtube": "https://www.youtube.com", "gmail": "https://mail.google.com", "google": "https://www.google.com",
         "facebook": "https://www.facebook.com", "instagram": "https://www.instagram.com", "twitter": "https://x.com",
         "github": "https://github.com", "chatgpt": "https://chatgpt.com", "claude": "https://claude.ai",
         "netflix": "https://www.netflix.com", "amazon": "https://www.amazon.com", "wikipedia": "https://www.wikipedia.org",
         "reddit": "https://www.reddit.com", "linkedin": "https://www.linkedin.com", "maps": "https://maps.google.com",
         "google maps": "https://maps.google.com", "google drive": "https://drive.google.com",
         "whatsapp web": "https://web.whatsapp.com", "stack overflow": "https://stackoverflow.com",
         "twitch": "https://www.twitch.tv", "pinterest": "https://www.pinterest.com", "outlook": "https://outlook.live.com"}

SEARCH_SITES = {"youtube": "https://www.youtube.com/results?search_query=", "amazon": "https://www.amazon.com/s?k=",
                "flipkart": "https://www.flipkart.com/search?q=", "github": "https://github.com/search?q=",
                "wikipedia": "https://en.wikipedia.org/wiki/Special:Search?search=", "reddit": "https://www.reddit.com/search/?q=",
                "google maps": "https://www.google.com/maps/search/", "maps": "https://www.google.com/maps/search/",
                "google images": "https://www.google.com/search?tbm=isch&q=", "spotify": "https://open.spotify.com/search/",
                "stack overflow": "https://stackoverflow.com/search?q=", "linkedin": "https://www.linkedin.com/search/results/all/?keywords=",
                "twitter": "https://x.com/search?q=", "pinterest": "https://www.pinterest.com/search/pins/?q=",
                "netflix": "https://www.netflix.com/search?q=", "google drive": "https://drive.google.com/drive/search?q="}

_SITE = "|".join(sorted(map(re.escape, SEARCH_SITES), key=len, reverse=True))

_FIND = r"(?:search|find|look up|look for|look|show me|show|find me|search up|get me)"

SITE_SEARCH = [  # (pattern, site group, topic group)
    (re.compile(rf"{_FIND}(?: for| up)? (.+?) (?:on|in|at|from|using|over)(?: the)? ({_SITE})(?: website| site| app)?"), 2, 1),
    (re.compile(rf"{_FIND}(?: up)?(?: me)?(?: for)?(?: on| in| at| into)?(?: the)? ({_SITE})(?: website| site| app)?"
                rf"(?: and| then)?(?: (?:search|find|look up|look for))?(?: for| about| on| regarding| of)? (.+)"), 1, 2),
    (re.compile(rf"(?:on|in|at)(?: the)? ({_SITE})(?: and)?(?: {_FIND})?(?: for| about| on| regarding| of)? (.+)"), 1, 2),
    (re.compile(rf"(?:the )?({_SITE}) (?:search|find|look up)(?: for| about)? (.+)"), 1, 2),
    (re.compile(rf"(?:open|go to|launch|start|visit|go on|pull up|bring up)(?: the)? ({_SITE})(?: website| site| app)?"
                rf"(?:(?: and| then| and then)? {_FIND}(?: me)?(?: for| about| on| regarding)?| (?:for|about|regarding)) (.+)"), 1, 2)]

def _topic(s):
    """'about how jarvis works' -> 'how jarvis works': what to search for, without the words around it."""
    s = re.sub(r"^(?:(?:about|for|regarding|some|me|videos?|songs?|clips?|results?|products?|articles?|posts?)\s+)+", "", s)
    return re.sub(r"\s+(?:videos?|please|for me)$", "", s).strip()

def site_search(t, apps):
    """'search on the youtube about how jarvis works', 'search youtube for cats', 'open amazon and search for shoes',
    'find lofi music on spotify' -> (what to show, [actions]); None when no site is being searched."""
    for rx, gs, gt in SITE_SEARCH:
        if (m := rx.fullmatch(t)) and (q := _topic(m[gt])) and not re.fullmatch(
                r"(?:the )?(?:tab|window|app|page|home ?page|website|site|home)s?", q):  # "show me the youtube tab"
            site = m[gs]
            if site == "spotify" and any(fold(a[0]) == "spotify" for a in apps):  # the app, not the web player
                return f"Searching Spotify for {q}", [{"open_url": "spotify:search:" + urllib.parse.quote(q)}]
            name = {"youtube": "YouTube", "github": "GitHub", "linkedin": "LinkedIn"}.get(site, site.title())
            base = f"https://www.amazon.{AMAZON_TLD.get(region_cc(), 'com')}/s?k=" if site == "amazon" else SEARCH_SITES[site]
            return f"Searching {name} for {q}", [{"open_url": base + urllib.parse.quote(q)}]  # your country's Amazon
    return None

SETTINGS_PAGES = {"wifi": "network-wifi", "wi fi": "network-wifi", "wireless": "network-wifi", "network": "network",
                  "internet": "network", "bluetooth": "bluetooth", "display": "display", "screen": "display",
                  "brightness": "display", "sound": "sound", "audio": "sound", "volume": "sound", "battery": "batterysaver",
                  "power": "powersleep", "sleep": "powersleep", "update": "windowsupdate", "updates": "windowsupdate",
                  "windows update": "windowsupdate", "apps": "appsfeatures", "default apps": "defaultapps",
                  "storage": "storagesense", "notification": "notifications", "notifications": "notifications",
                  "wallpaper": "personalization-background", "background": "personalization-background",
                  "personalization": "personalization", "theme": "themes", "themes": "themes", "colors": "colors",
                  "dark mode": "colors", "night light": "nightlight", "mouse": "mousetouchpad", "touchpad": "devices-touchpad",
                  "keyboard": "typing", "typing": "typing", "printer": "printers", "printers": "printers", "privacy": "privacy",
                  "camera": "privacy-webcam", "webcam": "privacy-webcam", "microphone": "privacy-microphone",
                  "mic": "privacy-microphone", "date and time": "dateandtime", "date": "dateandtime", "time": "dateandtime",
                  "language": "regionlanguage", "account": "yourinfo", "accounts": "yourinfo", "vpn": "network-vpn",
                  "hotspot": "network-mobilehotspot", "mobile hotspot": "network-mobilehotspot",
                  "airplane mode": "network-airplanemode", "focus": "quiethours", "do not disturb": "quiethours",
                  "taskbar": "taskbar", "lock screen": "lockscreen", "fonts": "fonts", "accessibility": "easeofaccess",
                  "clipboard": "clipboard", "multitasking": "multitasking", "about": "about", "system": "system",
                  "gaming": "gaming", "game mode": "gaming-gamemode", "startup": "startupapps", "startup apps": "startupapps",
                  "recovery": "recovery", "activation": "activation", "troubleshoot": "troubleshoot",
                  "security": "windowsdefender", "windows security": "windowsdefender", "projector": "project",
                  "second screen": "project", "remote desktop": "remotedesktop", "proxy": "network-proxy",
                  "ethernet": "network-ethernet", "location": "privacy-location", "nearby sharing": "crossdevice"}

OFFICE = {"sheet": ("Excel", "Excel.Application", "$a.UserControl = $true; $null = $a.Workbooks.Add(); $a.WindowState = -4137",
                    "https://docs.google.com/spreadsheets/create", "https://docs.google.com/spreadsheets/", "spreadsheet"),
          "doc": ("Word", "Word.Application", "$null = $a.Documents.Add(); $a.WindowState = 1",
                  "https://docs.google.com/document/create", "https://docs.google.com/document/", "document"),
          "slides": ("PowerPoint", "PowerPoint.Application",
                     "$p = $a.Presentations.Add(); $null = $p.Slides.Add(1, 1); $a.WindowState = 3",
                     "https://docs.google.com/presentation/create", "https://docs.google.com/presentation/", "presentation")}

OFFICE_RX = re.compile(r"(?:(open|create|make|start|launch|get|give me|i want|i need|bring up|pull up)(?: up)?(?: me)? )?"
                       r"(?:a |an |the |my |one )?((?:brand new|new|blank|empty|fresh|clean)(?: (?:new|blank|empty))? )?"
                       r"(google |microsoft |ms )?(excel|spreadsheet|sheets?|workbook|word|document|docs?|power ?point|"
                       r"presentation|slides?|slide deck|deck|ppt)(?: (sheet|spreadsheet|file|workbook|document|doc|"
                       r"presentation|deck|slides?))?(?: file)?")

def office_command(t, apps):
    """'open excel', 'open the spreadsheet', 'open a blank spreadsheet', 'create a new word document',
    'new google doc', 'make a presentation': Office when it is installed (a blank one made through its own COM,
    so it is ready to type in), else Google Sheets / Docs / Slides in the browser."""
    m = OFFICE_RX.fullmatch(t)
    if not m or not (m[1] or m[2] or m[3]):
        return None  # a stray "deck" or "word" is not a command
    word = m[4].replace(" ", "")
    kind = ("sheet" if word in ("excel", "spreadsheet", "sheet", "sheets", "workbook") else
            "doc" if word in ("word", "document", "doc", "docs") else "slides")
    app, prog, add, new_url, home_url, what = OFFICE[kind]
    blank = bool(m[2]) or m[1] in ("create", "make", "give me", "i want", "i need")
    web = (m[3] or "").strip() == "google" or word in ("docs", "sheets") or not any(fold(a[0]) == fold(app) for a in apps)
    if web:
        return (f"Opening a blank Google {what}", [{"open_url": new_url}]) if blank else \
            (f"Opening Google {what}s", [{"open_url": home_url}])
    if not blank:
        return "Opening " + app, [{"open_app": app}]
    return f"Opening a blank {what} in {app}", [{"powershell": (
        f"$a = try {{ [Runtime.InteropServices.Marshal]::GetActiveObject('{prog}') }} catch {{ New-Object -ComObject {prog} }}; "
        f"$a.Visible = $true; {add}; 'opened a blank {what}'")}, {"switch": app}]

def _quick_one(t, text, apps, guides=()):
    """One everyday command, already lower-cased and cleaned: (what to show, [actions]) or None."""
    if guides and (hit := guide_key(t, guides)):  # the app in front's own key: "new slide", "make it bold"
        return f"{hit[0][:1].upper()}{hit[0][1:]} ({hit[2]})", [{"press": hit[1]}]
    if t in QUICK_KEYS:
        return t.capitalize(), [{"press": QUICK_KEYS[t]}]
    if t in QUICK_WORDS:
        return "Media: " + t, [{"media": QUICK_WORDS[t]}]
    if m := re.fullmatch(r"(?:keep|continue|go on|carry on|start|auto)(?: on)? scroll(?:ing)?(?: (down|up))?(?: slowly)?|"
                         r"auto ?scroll(?: (down|up))?", t):  # "keep scrolling": hands-free, till you say stop
        d = m[1] or m[2] or "down"
        return f"Scrolling {d} till you say stop", [{"autoscroll": d}]
    if re.fullmatch(r"(?:stop|skip|end|no more|enough|pause|quit)(?: the)? (?:scroll|scrolling|auto ?scroll)(?: now)?", t):
        return "Stopped scrolling", [{"autoscroll": "off"}]
    if m := re.fullmatch(r"(?:scroll|go|move) (down|up)(?: (a lot|a bit|a little|more|fast|slightly|slowly))?", t):
        amount = {"a lot": 15, "more": 10, "fast": 15, "a bit": 3, "a little": 3, "slightly": 2, "slowly": 2}.get(m[2], 6)
        return "Scrolling " + m[1], [{"scroll": f"{m[1]} {amount}"}]
    if m := re.fullmatch(r"(?:scroll |go )?(?:to )?(?:the )?(top|bottom)(?: of the page)?", t):
        return "Scrolling to the " + m[1], [{"scroll": m[1]}]
    if re.fullmatch(r"(?:left |single )?(?:click|tap)(?: (?:it|this|that|on it))?|select (?:it|this|that)|press it", t):
        return "Click", [{"mouse": "click"}]
    if re.fullmatch(r"double (?:click|tap)(?: (?:it|this|that))?|open (?:it|this|that)", t):
        return "Double click", [{"mouse": "double"}]
    if re.fullmatch(r"right (?:click|tap)(?: (?:it|this|that))?", t):
        return "Right click", [{"mouse": "right"}]
    if m := re.fullmatch(r"zoom (in|out)", t):
        return "Zoom " + m[1], [{"zoom": m[1]}]
    if re.fullmatch(r"turn (?:the )?(?:volume )?(?:up|down)|(?:turn )?(?:the )?volume (?:up|down)|turn it (?:up|down)|louder|quieter|softer", t):
        d = "up" if "up" in t or t == "louder" else "down"
        return "Volume " + d, [{"volume": d}]
    if re.fullmatch(r"close (?:this |the )?(?:window|app|program)|close it", t):
        return "Closing", [{"window": "close"}]
    if re.fullmatch(r"minimi[sz]e(?: (?:this|it|the window))?", t):
        return "Minimize", [{"window": "min"}]
    if re.fullmatch(r"maximi[sz]e(?: (?:this|it|the window))?", t):
        return "Maximize", [{"window": "max"}]
    if SEND_ONLY.fullmatch(t):  # "send it": the message already in the box
        return "Sending", [{"send": ""}]
    if (m := re.fullmatch(r"(?:type|write|dictate) (.+)", text.strip(" .,!?"), re.I)) and not re.match(
            r"(?:a|an|the|my|me|to|about|something|some|note|email|letter|message|story|poem)\b|.*\b(?:in|on|into|using) \w+$",
            m[1], re.I):  # "type hello" is quick; "write a note in notepad" needs the AI
        words, send = split_send(m[1])
        return ("Typing and sending", [{"type": words}, {"send": ""}]) if send else ("Typing", [{"type": words}])
    if t in ("what time is it", "what's the time", "whats the time", "what is the time", "tell me the time", "the time",
             "current time", "time"):
        return time.strftime("It's %I:%M %p.").replace("It's 0", "It's "), []  # an answer, not an action
    if t in ("what is the date", "what's the date", "whats the date", "what day is it", "what is today's date",
             "today's date", "what is the day today", "what's today", "what day is today"):
        return time.strftime("Today is %A, %B %d.").replace(" 0", " "), []
    if re.fullmatch(r"(?:what is |what's |tell me )?(?:the |my )?battery(?: level| percentage| status)?|"
                    r"how much battery(?: do i have| is left)?(?: now)?", t):
        return system_battery(), []
    if re.fullmatch(r"(?:what is |what's |tell me )?(?:the |my )?(?:ram|memory|ram usage|memory usage)|"
                    r"how much (?:ram|memory)(?: is free| is used)?(?: now)?", t):
        return system_memory(), []
    if re.fullmatch(r"(?:what|which) (?:app|window|program) is (?:this|open in front|active|current|focused)|"
                    r"what am i looking at|current (?:window|app)", t):
        return active_window_title(), []
    if re.fullmatch(r"(?:what is |what's |tell me )?(?:on )?(?:my |the )?clipboard(?: contents)?|"
                    r"read (?:my |the )?clipboard|what did i copy", t):
        return clipboard_preview(), []
    if t in ("empty recycle bin", "clear recycle bin", "empty the recycle bin", "clear the recycle bin", "empty trash", "clear trash"):
        return "Empty recycle bin", [{"empty_recycle_bin": ""}]
    if m := re.fullmatch(r"(?:set )?(?:a )?timer (?:for )?(\d+)\s*(seconds?|secs?|minutes?|mins?|hours?|hrs?)", t):
        num, unit = int(m[1]), m[2]
        secs = num * (3600 if "h" in unit else 60 if "m" in unit else 1)
        return _voice_timer.start(secs), []
    if re.fullmatch(r"(?:how much time (?:is )?left(?: on the timer)?|timer status|check timer|time left)", t):
        return _voice_timer.status(), []
    if re.fullmatch(r"(?:cancel|stop|clear|delete|remove) (?:the )?timer", t):
        return _voice_timer.cancel(), []
    if re.fullmatch(r"(?:what is |what's |tell me )?(?:my )?(?:local )?ip(?: address)?|network status|internet status|am i connected(?: to the internet)?", t):
        return system_network(), []
    if re.fullmatch(r"(?:open|show|launch)(?: me)?(?: my)? (?:latest|recent|last) download(?:ed file)?", t):
        return open_latest_download(), []
    if re.fullmatch(r"(?:set )?(?:the )?volume (?:to )?(?:max|maximum|full|100%?)", t):
        return "Volume max", [{"volume": "up 50"}]
    if (math_ans := quick_math(text) or quick_math(t)) is not None:
        return math_ans, []
    if got := site_search(t, apps):  # before the plain search: "search on youtube about X" is a YouTube search
        return got
    if m := re.fullmatch(r"(?:what is |what's |whats |how is |how's |hows |tell me |show me |check |get )?(?:the )?"
                         r"(?:today's |todays |current )?weather(?: like| forecast| report| update)?(?: (?:for|in|at) (.+?))?"
                         r"(?: (today|now|right now|tomorrow|this week))?", t):
        q = "weather" + (" in " + m[1] if m[1] else "") + (" " + m[2] if m[2] in ("tomorrow", "this week") else "")
        return "Checking the weather", [{"search_web": q}]
    if m := re.fullmatch(r"(?:search google for|search for|google search|look up|search|google) (.+?)"
                         r"(?: on google| in google| on the internet| on internet| on the web| online)?", t):
        return "Searching", [{"search_web": m[1]}]
    if m := re.fullmatch(r"(?:(?:open|start|launch|run) )?(?:jupiter|jupyter)(?: (notebook|lab))?", t):  # no Start menu entry: it's a command
        tool = "lab" if m[1] == "lab" else "notebook"
        return "Starting Jupyter " + tool, [{"powershell": (
            "$j = Get-Command jupyter -ErrorAction SilentlyContinue; "
            f"if ($j) {{ Start-Process -FilePath $j.Source -ArgumentList '{tool}'; 'started' }} "
            f"else {{ python -c 'import {tool}' 2>$null; if ($LASTEXITCODE -eq 0) {{ Start-Process python "
            f"-ArgumentList '-m','{tool}'; 'started' }} else {{ 'NOTFOUND' }} }}")}]
    if t in ("install jupyter", "install jupiter", "install jupyter notebook"):
        return "Installing Jupyter", [{"powershell": "python -m pip install notebook 2>&1 | Select-Object -Last 1"}]
    if re.fullmatch(r"(?:please |can you |now )?skip(?: the| this| that)? (?:ad|ads|advert|advertisement)s?", t):
        return "Skipping the ad", [{"click": "Skip"}]  # YouTube's "Skip" / "Skip Ad" button
    if m := re.fullmatch(r"(?:play|open|watch|click|start)(?: on)?(?: the)? (first|second|third|fourth|fifth|top|1st|2nd|3rd|4th|5th|\d)"
                         r"(?: video| one| result| link| song)?", t):
        return "Playing video " + m[1], [{"play": m[1]}]
    if m := re.fullmatch(r"(?:play|watch|open)(?: the)?(?: video| song)? (.+?) (?:on youtube|video|video on youtube)", t):
        return "Playing " + m[1], [{"open_url": YT_SEARCH + urllib.parse.quote(m[1])}, {"wait": "4.5"}, {"play": "1"}]
    if m := re.fullmatch(r"(?:click|select|focus|go to|open|use|put the cursor in)(?: on| in)?(?: the)? "
                         r"(search|type|text|message|chat|address|url|comment|input|reply|prompt)(?: bar| box| field| area| input)?", t):
        return "Text box", [{"focus_input": m[1]}]
    if re.fullmatch(r"(?:start )?(?:dictate|dictation|dictation mode|typing mode|start typing|type for me|take dictation)", t):
        return "Ready to type", [{"dictate": "on"}]
    if (m := re.fullmatch(r"(?:play|watch) (.+)", t)) and not re.search(r" on (?!youtube)\w+$", t):
        return "Playing " + m[1], [{"play": m[1]}]  # on the page, else found on YouTube
    if m := re.fullmatch(r"(?:switch|go|jump|change|move) (?:back )?to (?:the )?tab (\d)", t):
        return "Tab " + m[1], [{"press": "ctrl+" + m[1]}]
    if m := re.fullmatch(r"(?:(?:switch|go|jump|change|move)(?: back)? to|(?:open|show(?: me)?|select|find|focus))(?: the| my)? (.+?) tab", t):
        return "Switching to the " + m[1] + " tab", [{"tab": m[1]}]
    if m := re.fullmatch(r"(?:switch|jump|change|move|alt tab)(?: back)? to (?:the )?(.+?)(?: window| app)?"
                         r"(?: from now on| for now| instead)?", t):  # "from now on" is when, not part of the name
        return "Switching to " + m[1], [{"switch": m[1]}]
    if m := re.fullmatch(r"(?:open|show|go to)(?: me)?(?: my| the)? (desktop|downloads|documents|pictures|music|videos)(?: folder)?", t):
        return "Opening " + m[1], [{"open_folder": m[1]}]
    if got := office_command(t, apps):
        return got
    if (m := re.fullmatch(r"(?:open |show |go to |launch |take me to |show me |change )?(?:the |my )?(?:windows )?(.+?) "
                          r"(?:settings?|options|preferences)(?: page)?", t)) and m[1] in SETTINGS_PAGES:
        return f"Opening {m[1]} settings", [{"open_url": "ms-settings:" + SETTINGS_PAGES[m[1]]}]
    if m := re.fullmatch(r"(?:open|launch|start|run|go to|visit)(?: the)?(?: website| site)? (.+?)(?: website| site)?", t):
        name = m[1].replace(" dot ", ".")
        exact = next((a for a in apps if fold(a[0]) == fold(name)), None)
        if exact:
            return "Opening " + exact[0], [{"open_app": exact[0]}]
        if name in SITES:
            return "Opening " + name, [{"open_url": SITES[name]}]
        if re.fullmatch(r"[\w-]+(?:\.[\w-]+)+", name):
            return "Opening " + name, [{"open_url": "https://" + name}]
        if search_apps(apps, name, 1):
            return "Opening " + name, [{"open_app": name}]
        return None
    if m := re.fullmatch(r"(?:move|put|take|bring)(?: the| my)? (?:mouse|cursor|pointer)(?: over)? (?:to|on|onto|over) (?:the )?(.+)", t):
        return "Moving to " + m[1], [{"move": m[1]}]
    if (m := re.fullmatch(r"(?:click|press|tap|select|choose)(?: on)?(?: the)? (.+)", t)) and m[1] not in (
            "it", "this", "that", "here", "there", "enter", "escape"):
        return "Clicking " + m[1], [{"click": m[1]}]
    return None

SEND_ONLY = re.compile(r"(?:(?:now|ok|okay|and|then|please)\s+)*(?:send|submit|hit send|click send|press send)"
                       r"(?: it| this| that| the message| now| it now)?")

_SEND_TAIL = re.compile(r"(?:\s*[,.;]\s*(?:(?:and|then)\s+)?|\s+(?:and|then|and then)\s+)(?:send|submit|hit send|click send|press send|press enter|hit enter)"
                        r"(?: it| this| that| the message| now| it now)?[\s.!]*$", re.I)

def split_send(words):
    """'hi how are you and send it' -> ('hi how are you', True): what to type, and whether to send it after."""
    m = _SEND_TAIL.search(words)
    return (words[:m.start()].strip(" ,"), True) if m and words[:m.start()].strip(" ,") else (words, False)

def quick_command(text, apps, guides=None):
    """(what to show, [actions]) for "scroll down", "click", "open youtube", "click on videos", "go back",
    "type hello", the front app's own shortcuts ("new slide", "bold") and chains like "open youtube and click on
    trending"; None when it needs the AI."""
    guides = front_guides() if guides is None else guides

    def one(part):
        t = " ".join(re.sub(r"[^\w\s']", " ", re.sub(r"(?<=\w)\.(?=\w)", " dot ", part.lower())).split())
        t = re.sub(r"^((please|hey|hi|hello|ok|okay|can you|could you|would you|just|now) )+", "", t)
        t = re.sub(r"( (please|now|for me|here|there|again))+$", "", t)
        t = " ".join(QUICK_HEARD.get(w, w) for w in t.split())
        if t in ("like", "lick"):
            t = "click"  # Vosk's small model writes a short "click" as "like"
        for heard, word in SPLIT_WORDS:  # "you tube" -> "youtube"
            t = re.sub(rf"\b{heard}\b", word, t)
        got = _quick_one(t, part, apps, guides)
        if not got:  # a small mishearing: "scroll dawn", "double clic"
            near = difflib.get_close_matches(t, QUICK_PHRASES, 1, 0.86)
            got = _quick_one(near[0], near[0], apps) if near and near[0] != t else None
        return got
    got = one(text)
    if got and got[1] and (next(iter(got[1][0])) in ("type", "search_web") or got[0].startswith("Searching")):
        return got  # "type cats and dogs", "search youtube for salt and pepper": the "and" belongs to what you said
    parts = [p for p in re.split(r"\s*,\s*(?:(?:and\s+)?then\s+|and\s+)?|\s+and then\s+|\s+then\s+|\s+and\s+",  # ", then"
                                 text.strip(" .")) if p.strip()]
    steps = [one(p) for p in parts] if len(parts) > 1 else []
    if not (steps and all(steps)):
        return got
    acts = []  # every part is a command of its own: do them in order
    for i, (_, a) in enumerate(steps):
        acts += a
        if i < len(steps) - 1 and any(k in ("open_url", "open_app", "search_web") for x in a for k in x):
            acts.append({"wait": "3.5"})  # let the page or app appear before the next step
    return steps[0][0] + ", then " + steps[-1][0].lower(), acts

YT_SEARCH = SEARCH_SITES["youtube"]

AMAZON_TLD = {"91": "in", "44": "co.uk", "49": "de", "33": "fr", "39": "it", "34": "es", "81": "co.jp", "61": "com.au",
              "971": "ae", "65": "sg", "1": "com"}

# These upstream callbacks may have side effects; do not call them in the planner.
class UnsupportedPlan(Exception): pass
def _unsupported(*args,**kwargs): raise UnsupportedPlan("This operation is not enabled in the lightweight Leo bridge.")
class _DisabledTimer:
    start=status=cancel=staticmethod(_unsupported)
_voice_timer=_DisabledTimer()
clipboard_preview=open_latest_download=system_network=system_battery=system_memory=active_window_title=_unsupported
quick_math=lambda *a: None
front_guides=lambda: []
guide_key=lambda *a: None
region_cc=lambda: "91"

def main():
    req=json.loads(os.environ.get("LEO_ZEHEN_REQUEST","{}")); op=req.get("op")
    if op not in ("plan","apps","open"):
        raise ValueError("Unknown adapter action")
    cached=req.get('inventory'); apps=[tuple(a) for a in cached if isinstance(a,list) and len(a)==2 and all(isinstance(x,str) for x in a)] if isinstance(cached,list) else installed_apps()
    if op=="apps": return {"apps":[a[0] for a in apps],"inventory":apps}
    if op=="open":
        name=req.get("name",""); matches=[a for a in apps if fold(a[0])==fold(name)]
        if len(matches)!=1: raise ValueError("One exact installed Start menu application is required")
        if re.search(r"(?i)terminal|command prompt|powershell|registry|credential|security|uninstall|task manager|installer|setup",matches[0][0]): raise ValueError("This application is protected")
        launch(matches[0][1]); return {"opened":matches[0][0],"inventory":apps}
    task=req.get("task","");
    if not isinstance(task,str) or len(task)>2000: raise ValueError("Invalid task")
    try: result=quick_command(task,apps,guides=[])
    except UnsupportedPlan as e: return {"blocked":str(e)}
    if result is None: return {"plan":None,"apps":[a[0] for a in apps],"inventory":apps}
    return {"plan":{"summary":result[0],"actions":result[1]},"apps":[a[0] for a in apps],"inventory":apps}

if __name__=="__main__":
    try: print(json.dumps(main(),ensure_ascii=True))
    except Exception as e: print(json.dumps({"error":str(e)},ensure_ascii=True))
