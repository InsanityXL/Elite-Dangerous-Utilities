<# :
@echo off
set "SELF=%~f0"
powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "iex (Get-Content -LiteralPath $env:SELF -Raw)"
exit /b
#>
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$ErrorActionPreference = 'Stop'
$binds = "$env:LOCALAPPDATA\Frontier Developments\Elite Dangerous\Options\Bindings"
$cfg = "$env:APPDATA\EliteBinds\backupfolder.txt"
$script:file = $null

# VoiceAttack report wording -> names inside the .binds file
$map = @'
Flight throttle: Forward only=ToggleReverseThrottleInput
Drive throttle: Forward only=BuggyToggleReverseThrottleInput
Wingman nav-lock=WingNavLock
Secondary fire=SecondaryFire
Cycle next fire group=CycleFireGroupNext
Cycle previous fire group=CycleFireGroupPrevious
Increase sensor zoom=RadarIncreaseRange
Landing gear=LandingGearToggle
Use shield cell=UseShieldCell
shutdown field neutraliser=TriggerFieldNeutraliser
Use chaff launcher=FireChaffLauncher
Charge ECM=ChargeECM
Galaxy cam yaw right=CamYawRight
Drive assist=ToggleDriveAssist
Previous camera=VanityCameraScrollLeft
Next camera=VanityCameraScrollRight
Enter free camera=ToggleFreeCam
Toggle HUD=FreeCamToggleHUD
Camera/Ship controls toggle=ToggleAdvanceMode
Attach/Detach camera=FixCameraRelativeToggle,FixCameraWorldToggle,ToggleRotationLock
Play / Pause=GalnetAudio_Play_Pause
Skip Forward=GalnetAudio_SkipForward
Skip Backward=GalnetAudio_SkipBackward
Clear Queue=GalnetAudio_ClearQueue
Enter FSS mode=ExplorationFSSEnter
Exit mode=ExplorationSAAExitThirdPerson
Item wheel left=HumanoidItemWheelButton_XLeft
Item wheel right=HumanoidItemWheelButton_XRight
Item wheel up=HumanoidItemWheelButton_YUp
Item wheel down=HumanoidItemWheelButton_YDown
Fire Weapon/Use Tool=HumanoidPrimaryFireButton
Aim down sights=HumanoidZoomButton
Switch Weapon=HumanoidSwitchWeapon
Select next weapon=HumanoidSelectNextWeaponButton
Select previous weapon=HumanoidSelectPreviousWeaponButton
Select next grenade=HumanoidSelectNextGrenadeTypeButton
Select previous grenade=HumanoidSelectPreviousGrenadeTypeButton
Clear Authority Level=HumanoidClearAuthorityLevel
Use Energy Cell=HumanoidBattery
Use Health Pack=HumanoidHealthPack
Select Frag=HumanoidSelectFragGrenade
Select EMP=HumanoidSelectEMPGrenade
Select Shield Grenade=HumanoidSelectShieldGrenade
'@ -split "`r?`n" | ForEach-Object { ,($_ -split '=') }

function Pick {
  $d = New-Object Windows.Forms.OpenFileDialog
  $d.Filter = 'Binds files|*.binds'; $d.InitialDirectory = $binds
  if ($d.ShowDialog() -eq 'OK') { $d.FileName }
}
function Read-Binds($path) {
  $out = [ordered]@{}
  foreach ($n in ([xml](Get-Content -LiteralPath $path -Raw)).Root.ChildNodes) {
    $slots = @($n.ChildNodes | Where-Object { $_.Name -in 'Primary','Secondary','Binding' })
    if (!$slots) { continue }
    $text = foreach ($s in $slots) {
      if ($s.Device -ne '{NoDevice}') {
        $keys = @($s.Modifier | ForEach-Object { $_.Key }) + $s.Key
        "$(($keys | Where-Object { $_ }) -join ' + ') [$($s.Device)]"
      }
    }
    $out[$n.Name] = (@($text) -join ';  ')
  }
  $out
}
# Menu sections: each entry marks the first control of a section, in file order
$sections = @{}
@'
MouseReset=General > Mouse controls
YawAxisRaw=Ship > Flight rotation
LateralThrustRaw=Ship > Flight thrust
UseAlternateFlightValuesToggle=Ship > Alternate flight controls
ThrottleAxis=Ship > Flight throttle
YawAxis_Landing=Ship > Flight landing overrides
ToggleFlightAssist=Ship > Flight miscellaneous
SelectTarget=Ship > Targeting
PrimaryFire=Ship > Weapons
ToggleButtonUpInput=Ship > Cooling
ShipSpotLightToggle=Ship > Miscellaneous
UIFocus=Ship > Mode switches
UI_Up=General > Interface mode
HeadLookReset=General > Headlook mode
CamPitchAxis=General > Galaxy map
ToggleDriveAssist=SRV > Driving
SelectTarget_Buggy=SRV > Driving targeting
BuggyTurretYawAxisRaw=SRV > Turret
DriveSpeedAxis=SRV > Driving throttle
IncreaseEnginesPower_Buggy=SRV > Driving miscellaneous
UIFocus_Buggy=SRV > Driving mode switches
MultiCrewToggleMode=Ship > Multi-crew
OrderRequestDock=Ship > Fighter orders
PhotoCameraToggle=General > Camera suite
FreeCamToggleHUD=General > Free camera
CommanderCreator_Undo=General > Holo-me
GalnetAudio_Play_Pause=General > Playlist
ExplorationFSSCameraPitch=Ship > Full spectrum scanner (FSS)
ExplorationSAAChangeScannedAreaViewToggle=Ship > Detailed surface scanner
HumanoidForwardAxis=On foot > On foot
GalaxyMapOpen_Humanoid=On foot > Mode switches
StoreEnableRotation=General > Store camera
HumanoidEmoteSlot1=On foot > Emotes
PlaceSettlement=General > Settlement placement
'@ -split "`r?`n" | ForEach-Object { $k,$v = $_ -split '=', 2; $sections[$k] = $v }
function Get-Locations($path) {
  $out = @{}; $current = ''
  foreach ($n in ([xml](Get-Content -LiteralPath $path -Raw)).DocumentElement.ChildNodes) {
    if ($sections.ContainsKey($n.Name)) { $current = $sections[$n.Name] }
    $out[$n.Name] = $current
  }
  $out
}
function Show-Rows($cols, $rows) {
  $where = Get-Locations $script:file
  $index = [array]::IndexOf([object[]]$cols, 'Control')
  $t = New-Object Data.DataTable
  foreach ($c in @('Location in Elite') + $cols) { [void]$t.Columns.Add($c) }
  foreach ($r in $rows) { [void]$t.Rows.Add([object[]](@($where[[string]$r[$index]]) + $r)) }
  $search.Text = ''
  $grid.DataSource = $t.DefaultView
}
function Need-File {
  if (!$script:file) { $script:file = Pick }
  if ($script:file) { $form.Text = "Elite Binds - $(Split-Path $script:file -Leaf)" }
  [bool]$script:file
}
function Open-File {
  $p = Pick; if (!$p) { return }
  $script:file = $p; [void](Need-File)
  $b = Read-Binds $p
  Show-Rows 'Control','Bound to' @($b.Keys | ForEach-Object { ,@($_, $b[$_]) })
}
function Backup {
  $d = New-Object Windows.Forms.FolderBrowserDialog
  $d.Description = 'Choose where to keep backups'
  if (Test-Path -LiteralPath $cfg) { $d.SelectedPath = Get-Content -LiteralPath $cfg }
  if ($d.ShowDialog() -ne 'OK') { return }
  New-Item -ItemType Directory -Force (Split-Path $cfg) | Out-Null
  Set-Content -LiteralPath $cfg $d.SelectedPath
  $src = @(Get-ChildItem -LiteralPath $binds -Filter *.binds)
  if (!$src) { throw "No .binds files found in $binds" }
  $dest = Join-Path $d.SelectedPath ('EliteBinds_' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'))
  New-Item -ItemType Directory $dest | Out-Null
  $src | Copy-Item -Destination $dest
  [void][Windows.Forms.MessageBox]::Show("Copied $($src.Count) file(s) to`n$dest")
}
function Compare-Files {
  if (!(Need-File)) { return }
  $other = Pick; if (!$other) { return }
  $a = Read-Binds $script:file; $b = Read-Binds $other
  $rows = @(@($a.Keys) + @($b.Keys) | Select-Object -Unique |
    Where-Object { $a[$_] -cne $b[$_] } | ForEach-Object { ,@($_, $a[$_], $b[$_]) })
  Show-Rows 'Control',"Open: $(Split-Path $script:file -Leaf)","Other: $(Split-Path $other -Leaf)" $rows
  if (!$rows) { [void][Windows.Forms.MessageBox]::Show('No differences in the binds.') }
}
function Check-Report {
  if (!(Need-File)) { return }
  $w = New-Object Windows.Forms.Form
  $w.Text = 'Paste the VoiceAttack report'; $w.Size = '700,450'
  $box = New-Object Windows.Forms.TextBox
  $box.Multiline = $true; $box.ScrollBars = 'Vertical'; $box.Dock = 'Fill'; $box.MaxLength = 0
  $ok = New-Object Windows.Forms.Button
  $ok.Text = 'Check'; $ok.Dock = 'Bottom'; $ok.DialogResult = 'OK'
  $w.Controls.AddRange(@($box, $ok))
  if ($w.ShowDialog() -ne 'OK') { return }
  $b = Read-Binds $script:file
  $rows = @(foreach ($line in ($box.Text -split "`r?`n" | Where-Object { $_ -match 'missing in Elite' })) {
    $name = ($line -replace '^.*?missing in Elite:\s*', '')
    $hit = $map | Where-Object { $name -like "*$($_[0])*" } | Select-Object -First 1
    if (!$hit) { ,@($name, '?', 'Not recognised - check by hand', ''); continue }
    foreach ($tag in ($hit[1] -split ',')) {
      $state = if ($b[$tag] -like '*`[Keyboard`]*') { 'OK' } else { 'MISSING' }
      if ($tag -eq 'CamYawRight' -and $state -eq 'OK') {
        $k = { param($v) $v -split ';  ' | Where-Object { $_ -like '*`[Keyboard`]' } }
        if (@(& $k $b[$tag]) | Where-Object { @(& $k $b['CycleNextPanel']) -contains $_ }) { $state = 'CLASH' }
      }
      ,@($name, $tag, $state, $b[$tag])
    }
  })
  if (!$rows) { [void][Windows.Forms.MessageBox]::Show('No "missing in Elite" lines found.'); return }
  Show-Rows 'Report line','Control','Status','Bound to' $rows
}

Add-Type -Namespace W -Name In -MemberDefinition @'
[DllImport("user32.dll")] public static extern short GetAsyncKeyState(int key);
[StructLayout(LayoutKind.Sequential)] public struct JOY { public int size, flags, x, y, z, r, u, v, buttons, button, pov, r1, r2; }
[DllImport("winmm.dll")] public static extern int joyGetPosEx(int id, ref JOY info);
'@

$vk = [ordered]@{}
65..90 | ForEach-Object { $vk[[object]$_] = "Key_$([char]$_)" }
0..9 | ForEach-Object { $vk[[object](48+$_)] = "Key_$_"; $vk[[object](96+$_)] = "Key_Numpad_$_" }
1..12 | ForEach-Object { $vk[[object](111+$_)] = "Key_F$_" }
$names = 'Backspace=8 Tab=9 Enter=13 CapsLock=20 Space=32 PageUp=33 PageDown=34 End=35 Home=36 LeftArrow=37 UpArrow=38 RightArrow=39 DownArrow=40 Insert=45 Delete=46 Numpad_Multiply=106 Numpad_Add=107 Numpad_Subtract=109 Numpad_Decimal=110 Numpad_Divide=111 LeftShift=160 RightShift=161 LeftControl=162 RightControl=163 LeftAlt=164 RightAlt=165 SemiColon=186 Equals=187 Comma=188 Minus=189 Period=190 Slash=191 Apostrophe=192 LeftBracket=219 BackSlash=220 RightBracket=221 Hash=222 Grave=223'
foreach ($p in $names -split ' ') { $n,$c = $p -split '='; $vk[[object][int]$c] = "Key_$n" }
$mouse = [ordered]@{}
foreach ($p in @(@(1,'Mouse_1'),@(2,'Mouse_2'),@(4,'Mouse_3'),@(5,'Mouse_4'),@(6,'Mouse_5'))) { $mouse[[object]$p[0]] = $p[1] }

$lists = @{
  Keyboard = @($vk.Values)
  Mouse = @($mouse.Values) + 'Pos_Mouse_ZAxis','Neg_Mouse_ZAxis','Mouse_XAxis','Mouse_YAxis'
}
$joyList = @(1..39 | ForEach-Object { "Joy_$_" }) + @(foreach ($h in 1..4) { foreach ($d in 'Up','Down','Left','Right') { "Joy_POV$h$d" } }) + @('X','Y','Z','RX','RY','RZ','U','V' | ForEach-Object { "Joy_${_}Axis" })

function Get-Pressed {
  foreach ($c in @($vk.Keys) + @($mouse.Keys)) {
    if ([W.In]::GetAsyncKeyState($c) -band 0x8000) {
      if ($vk.Contains([object]$c)) { "Keyboard|$($vk[[object]$c])" } else { "Mouse|$($mouse[[object]$c])" }
    }
  }
  foreach ($id in 0..15) {
    $j = New-Object W.In+JOY; $j.size = 52; $j.flags = 255
    if ([W.In]::joyGetPosEx($id, [ref]$j) -ne 0) { continue }
    foreach ($bit in 0..31) { if ($j.buttons -band (1 -shl $bit)) { "Joy|Joy_$($bit+1)" } }
    $dir = @{ 0='Up'; 9000='Right'; 18000='Down'; 27000='Left' }[$j.pov]
    if ($dir) { "Joy|Joy_POV1$dir" }
  }
}

function Set-Row($i, $device, $key) {
  $script:rows[$i][0].Text = $device
  $script:rows[$i][1].Text = $key
}
function Load-Slot {
  $node = $script:node.SelectSingleNode($script:slot.Text)
  $mods = @($node.SelectNodes('Modifier'))
  foreach ($i in 0,1) {
    if ($i -lt $mods.Count) { Set-Row $i $mods[$i].Device $mods[$i].Key } else { Set-Row $i '' '' }
  }
  if ($node.Device -eq '{NoDevice}') { Set-Row 2 '' '' } else { Set-Row 2 $node.Device $node.Key }
}
function New-Ctl($type, $x, $y, $w, $text) {
  $c = New-Object "Windows.Forms.$type"
  $c.Location = "$x,$y"; $c.Width = $w; $c.Text = $text
  $script:dlg.Controls.Add($c); $c
}
function Stop-Capture($message) {
  $script:timer.Stop()
  foreach ($b in $script:buttons) { $b.Enabled = $true }
  $script:info.Text = $message
}

function Edit-Binding {
  if (!$script:file -or !$grid.CurrentRow) { return }
  $view = $grid.CurrentRow.DataBoundItem
  $name = [string]$view['Control']
  $xml = New-Object Xml.XmlDocument
  $xml.PreserveWhitespace = $true
  $xml.Load($script:file)
  $script:node = $xml.DocumentElement.SelectSingleNode($name)
  if (!$script:node) { return }
  if (@($script:node.SelectNodes('Binding|Primary|Secondary')).Count -eq 0) { return }

  $script:dlg = New-Object Windows.Forms.Form
  $dlg.Text = "Edit $name"; $dlg.ClientSize = '470,280'; $dlg.StartPosition = 'CenterParent'; $dlg.FormBorderStyle = 'FixedDialog'
  [void](New-Ctl Label 15 18 90 'Slot')
  $script:slot = New-Ctl ComboBox 110 15 160 ''
  $slot.DropDownStyle = 'DropDownList'
  foreach ($s in $script:node.SelectNodes('Binding|Primary|Secondary')) { [void]$slot.Items.Add($s.Name) }

  $sticks = @($xml.SelectNodes('//*[@Device]') | ForEach-Object { $_.Device } | Where-Object { $_ -notin 'Keyboard','Mouse','{NoDevice}' } | Sort-Object -Unique)
  $script:sticks = $sticks
  $script:rows = @()
  $y = 55
  foreach ($caption in 'Hold (optional)','Hold 2 (optional)','Press') {
    [void](New-Ctl Label 15 ($y+3) 95 $caption)
    $dev = New-Ctl ComboBox 110 $y 160 ''
    $key = New-Ctl ComboBox 280 $y 175 ''
    [void]$dev.Items.AddRange([object[]](@('Keyboard','Mouse') + $sticks))
    $dev.Tag = $key
    $dev.Add_TextChanged({
      $k = $this.Tag; $k.Items.Clear()
      if (!$this.Text) { return }
      $l = if ($lists.ContainsKey($this.Text)) { $lists[$this.Text] } else { $joyList }
      $k.Items.AddRange([object[]]$l)
    })
    $script:rows += ,@($dev, $key)
    $y += 35
  }
  $script:info = New-Ctl Label 15 165 440 'Pick from the lists, or click Press input.'
  $info.Height = 40
  $capture = New-Ctl Button 15 215 105 'Press input'
  $clear = New-Ctl Button 130 215 105 'Clear slot'
  $save = New-Ctl Button 245 215 105 'Save'
  $close = New-Ctl Button 360 215 95 'Close'
  $close.DialogResult = 'Cancel'
  $script:buttons = @($capture, $clear, $save, $close)

  $script:timer = New-Object Windows.Forms.Timer
  $timer.Interval = 30
  $timer.Add_Tick({
    $now = @(Get-Pressed)
    if (!$script:ready) { if (!$now) { $script:ready = $true; $script:info.Text = 'Press your key, button or combo, then let go. Esc cancels.' }; return }
    if ([W.In]::GetAsyncKeyState(27) -band 0x8000) { Stop-Capture 'Cancelled.'; return }
    foreach ($n in $now) { if ($script:held -notcontains $n) { $script:held += $n } }
    if (!$script:held -or @($script:held | Where-Object { $now -notcontains $_ }).Count -eq 0) { return }
    $got = @($script:held | Select-Object -Last 3)
    $stick = $script:rows[2][0].Text
    if ($script:sticks -notcontains $stick) { $stick = $script:sticks | Select-Object -First 1 }
    foreach ($i in 0..2) { Set-Row $i '' '' }
    $start = 3 - $got.Count
    for ($i = 0; $i -lt $got.Count; $i++) {
      $d,$k = $got[$i] -split '\|'
      if ($d -eq 'Joy') { $d = $stick }
      $row = if ($i -eq $got.Count - 1) { 2 } else { $i }
      Set-Row $row $d $k
    }
    Stop-Capture 'Captured. Check it, then click Save.'
  })
  $capture.Add_Click({
    $script:held = @(); $script:ready = $false
    foreach ($b in $script:buttons) { $b.Enabled = $false }
    $script:info.Focus(); $script:timer.Start()
  })
  $clear.Add_Click({ foreach ($i in 0..2) { Set-Row $i '' '' }; $script:info.Text = 'Click Save to clear this slot.' })
  $save.Add_Click({ $script:dlg.DialogResult = 'OK' })
  $slot.Add_SelectedIndexChanged({ Load-Slot })
  $slot.SelectedIndex = 0

  $result = $dlg.ShowDialog($form)
  $timer.Stop(); $timer.Dispose()
  if ($result -ne 'OK') { return }

  $node = $script:node.SelectSingleNode($slot.Text)
  $dev = $rows[2][0].Text; $key = $rows[2][1].Text
  if ([bool]$dev -ne [bool]$key) { throw 'Choose both a device and a key on the Press row. Nothing saved.' }
  if ($key) {
    $clash = @($xml.DocumentElement.ChildNodes | Where-Object { $_.Name -ne $name -and $_.SelectNodes("*[@Device='$dev' and @Key='$key']").Count } | ForEach-Object { $_.Name })
    if ($clash) {
      $msg = "$key is also used by:`n$(($clash | Select-Object -First 20) -join "`n")`n`nSharing is often fine between ship, SRV and on foot. Save anyway?"
      if ([Windows.Forms.MessageBox]::Show($msg, 'Already in use', 'YesNo') -ne 'Yes') { return }
    }
  }
  foreach ($child in @($node.ChildNodes)) { [void]$node.RemoveChild($child) }
  $node.SetAttribute('Device', $(if ($key) { $dev } else { '{NoDevice}' }))
  $node.SetAttribute('Key', $key)
  foreach ($i in 0,1) {
    if ($key -and $rows[$i][0].Text -and $rows[$i][1].Text) {
      [void]$node.AppendChild($xml.CreateWhitespace("`r`n`t`t`t"))
      $m = $xml.CreateElement('Modifier')
      $m.SetAttribute('Device', $rows[$i][0].Text); $m.SetAttribute('Key', $rows[$i][1].Text)
      [void]$node.AppendChild($m)
    }
  }
  if ($node.HasChildNodes) { [void]$node.AppendChild($xml.CreateWhitespace("`r`n`t`t")) } else { $node.IsEmpty = $true }

  [void](Save-Bak $script:file)
  $writer = New-Object IO.StreamWriter($script:file, $false, (New-Object Text.UTF8Encoding($false)))
  try { $xml.Save($writer) } finally { $writer.Close() }

  $new = (Read-Binds $script:file)[$name]
  $cols = $view.Row.Table.Columns
  if ($cols.Contains('Bound to')) { $view['Bound to'] = $new }
  elseif (!$cols.Contains('Status') -and $view.Row.Table.TableName -ne 'Conflicts') { $view[2] = $new }
  if ($cols.Contains('Status')) { $view['Status'] = if ($new -like '*`[Keyboard`]*') { 'OK' } else { 'MISSING' } }
}

# ---- Stream Deck (built-in Hotkey buttons) ----
$linkFile = "$env:APPDATA\EliteBinds\links.json"
$qt = @{ Enter=16777220; Tab=16777217; Backspace=16777219; Insert=16777222; Delete=16777223; Home=16777232; End=16777233; LeftArrow=16777234; UpArrow=16777235; RightArrow=16777236; DownArrow=16777237; PageUp=16777238; PageDown=16777239; Space=32; SemiColon=59; Equals=61; Comma=44; Minus=45; Period=46; Slash=47; Apostrophe=39; LeftBracket=91; BackSlash=92; RightBracket=93; Hash=35; Grave=96; Numpad_Multiply=42; Numpad_Add=43; Numpad_Subtract=45; Numpad_Decimal=46; Numpad_Divide=47 }

function Save-Text($path, $text) { [IO.File]::WriteAllText($path, $text, (New-Object Text.UTF8Encoding($false))) }
function Find-Hotkeys($o, $slot) {
  if ($o -is [array]) { foreach ($i in $o) { Find-Hotkeys $i $slot } }
  elseif ($o -is [Management.Automation.PSCustomObject]) {
    if ($o.UUID -eq 'com.elgato.streamdeck.system.hotkey') { ,@($slot, $o) }
    else { foreach ($p in $o.PSObject.Properties) { Find-Hotkeys $p.Value $(if ($p.Name -match '^\d+,\d+$') { $p.Name } else { $slot }) } }
  }
}
# Keys a button sends, modifiers first, in .binds naming
function Get-ButtonKeys($h) {
  if ($h.KeyCtrl) { 'Key_LeftControl' }
  if ($h.KeyShift) { 'Key_LeftShift' }
  if ($h.KeyOption) { 'Key_LeftAlt' }
  $code = Get-Code $h
  if ($code -eq 13 -and ($h.KeyModifiers -band 16384)) { 'Key_Numpad_Enter' } else { $vk[[object]$code] }
}
function Get-Code($h) {
  if ([int]$h.VKeyCode -eq -1 -and [int]$h.NativeCode -ne 146) { [int]$h.NativeCode } else { [int]$h.VKeyCode }
}
# Elite Dangerous plugin (mhwlng) buttons store the control name
function Find-Plugin($o, $slot) {
  if ($o -is [array]) { foreach ($i in $o) { Find-Plugin $i $slot } }
  elseif ($o -is [Management.Automation.PSCustomObject]) {
    if ($o.UUID -like 'com.mhwlng.elite*' -and $o.Settings.function) { ,@($slot, $o) }
    else { foreach ($p in $o.PSObject.Properties) { Find-Plugin $p.Value $(if ($p.Name -match '^\d+,\d+$') { $p.Name } else { $slot }) } }
  }
}
function Get-Sets($control) {
  foreach ($s in $script:xml.DocumentElement.SelectSingleNode($control).SelectNodes('Primary|Secondary')) {
    if ($s.Device -eq 'Keyboard') { ,@(@($s.SelectNodes('Modifier') | ForEach-Object { $_.Key }) + $s.Key) }
  }
}
function Same($a, $b) { ((@($a) | Sort-Object) -join '+') -eq ((@($b) | Sort-Object) -join '+') }
function Set-Status($row) {
  $b = $row.Tag; $control = [string]$row.Cells['Control'].Value
  if (!$control) { $row.Cells['Status'].Value = 'Choose what this button should do'; return }
  $sets = @(Get-Sets $control)
  if ($b.other) { $row.Cells['Status'].Value = 'Not checked'; return }
  if ($b.plugin) { $row.Cells['Status'].Value = if ($sets) { 'OK - has a keyboard bind' } else { 'No keyboard bind - add one with Edit selected' }; return }
  $row.Cells['Status'].Value = if (!$sets) { 'No keyboard bind in Elite' }
    elseif ($sets | Where-Object { Same $_ $b.keys }) { 'OK - matches' }
    else { "Wrong key. Elite expects $($sets[0] -join ' + ')" }
}

function Update-Button {
  $row = $script:sg.CurrentRow; if (!$row) { return }
  if (Get-Process StreamDeck -ErrorAction SilentlyContinue) { throw 'Quit Stream Deck first (tray icon > Quit), then try again.' }
  if ($row.Tag.plugin) { throw 'This is a plugin button. It reads your binds itself, so add the bind with Edit selected on the main window.' }
  $control = [string]$row.Cells['Control'].Value; if (!$control) { throw 'Choose a control first.' }
  $set = $null
  foreach ($s in @(Get-Sets $control)) {
    $mods = @($s | Select-Object -SkipLast 1)
    $code = @($vk.Keys | Where-Object { $vk[[object]$_] -eq $s[-1] })
    if ($code -and !($mods | Where-Object { $_ -notin 'Key_LeftControl','Key_LeftShift','Key_LeftAlt' })) { $set = $s; break }
  }
  if (!$set) { throw "A Stream Deck Hotkey button can't be relied on to send this bind (for example Right Ctrl). Use 'Change Elite to match button' instead." }
  $b = $row.Tag
  $json = Get-Content -LiteralPath $b.file -Raw -Encoding UTF8 | ConvertFrom-Json
  $h = @(Find-Hotkeys $json '')[$b.n][1].Settings.Hotkeys[0]
  $code = [int]$code[0]; $name = $set[-1] -replace '^Key_'
  $h.KeyCtrl = $set -contains 'Key_LeftControl'; $h.KeyShift = $set -contains 'Key_LeftShift'
  $h.KeyOption = $set -contains 'Key_LeftAlt'; $h.KeyCmd = $false
  $h.KeyModifiers = [int]$h.KeyShift + 2 * [int]$h.KeyCtrl + 4 * [int]$h.KeyOption + 16384 * [int]($name -like 'Numpad*')
  $h.VKeyCode = $code; $h.NativeCode = $code
  $h.QTKeyCode = if ($qt.ContainsKey($name)) { $qt[$name] } elseif ($name -match '^F(\d+)$') { 16777263 + [int]$Matches[1] } elseif ($name -match '\d$') { 48 + [int]$name.Substring($name.Length - 1) } else { $code }
  [void](Save-Bak $b.file)
  Save-Text $b.file (ConvertTo-Json $json -Depth 100 -Compress)
  $b.keys = @($set); $row.Cells['Sends'].Value = $set -join ' + '; Set-Status $row
}

function Update-Elite {
  $row = $script:sg.CurrentRow; if (!$row) { return }
  if ($row.Tag.plugin) { throw 'This is a plugin button. It reads your binds itself, so add the bind with Edit selected on the main window.' }
  $control = [string]$row.Cells['Control'].Value; if (!$control) { throw 'Choose a control first.' }
  $keys = @($row.Tag.keys)
  $node = $script:xml.DocumentElement.SelectSingleNode($control)
  $slot = $node.SelectSingleNode("*[@Device='Keyboard']")
  if (!$slot) { $slot = $node.SelectSingleNode("Primary[@Device='{NoDevice}']|Secondary[@Device='{NoDevice}']") }
  if (!$slot) { throw 'Both slots are in use. Clear one with Edit selected first.' }
  if ([Windows.Forms.MessageBox]::Show("Set $control to $($keys -join ' + ') in your binds file? Close Elite first.", 'Confirm', 'YesNo') -ne 'Yes') { return }
  foreach ($c in @($slot.ChildNodes)) { [void]$slot.RemoveChild($c) }
  $slot.SetAttribute('Device', 'Keyboard'); $slot.SetAttribute('Key', $keys[-1])
  foreach ($k in @($keys | Select-Object -SkipLast 1)) {
    $m = $script:xml.CreateElement('Modifier'); $m.SetAttribute('Device', 'Keyboard'); $m.SetAttribute('Key', $k)
    [void]$slot.AppendChild($m)
  }
  if (!$slot.HasChildNodes) { $slot.IsEmpty = $true }
  [void](Save-Bak $script:file)
  $w = New-Object IO.StreamWriter($script:file, $false, (New-Object Text.UTF8Encoding($false)))
  try { $script:xml.Save($w) } finally { $w.Close() }
  foreach ($r in $script:sg.Rows) { Set-Status $r }
}

# Stream Deck stores a page or folder under an encoded form of its ID
function Get-FolderName($id) {
  $hex = $id -replace '-'
  $bits = -join (0..15 | ForEach-Object { [Convert]::ToString([Convert]::ToByte($hex.Substring($_ * 2, 2), 16), 2).PadLeft(8, '0') })
  $bits += '00'
  $name = -join (0..25 | ForEach-Object { '0123456789ABCDEFGHIJKLMNOPQRSTUV'[[Convert]::ToInt32($bits.Substring($_ * 5, 5), 2)] })
  ($name -creplace 'V','W' -creplace 'U','V') + 'Z'
}
# Every page and button of every profile
function Get-Inventory {
  foreach ($root in 'ProfilesV3','ProfilesV2') {
    $dir = "$env:APPDATA\Elgato\StreamDeck\$root"
    if (!(Test-Path -LiteralPath $dir)) { continue }
    foreach ($folder in Get-ChildItem -LiteralPath $dir -Directory -Filter *.sdProfile) {
      $top = Get-Content -LiteralPath "$($folder.FullName)\manifest.json" -Raw -Encoding UTF8 | ConvertFrom-Json
      $pages = @{}; $names = @{}; $n = 0
      foreach ($file in Get-ChildItem -LiteralPath $folder.FullName -Recurse -Filter manifest.json) {
        if ($file.Directory.FullName -eq $folder.FullName) { continue }
        $j = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        $actions = if ($j.Controllers) { ($j.Controllers | Where-Object { $_.Type -eq 'Keypad' }).Actions } else { $j.Actions }
        $pages[$file.Directory.Name] = @{ file=$file.FullName; actions=$actions }
      }
      foreach ($id in $top.Pages.Pages) { $n++; $names[(Get-FolderName $id)] = "Page $n" }
      foreach ($pass in 1..5) {
        foreach ($key in @($pages.Keys)) {
          foreach ($p in @($pages[$key].actions.PSObject.Properties)) {
            if ($p.Value.UUID -eq 'com.elgato.streamdeck.profile.openchild' -and $p.Value.Settings.ProfileUUID) {
              $label = ([string]@($p.Value.States)[0].Title -replace '\s+', ' ')
              $names[(Get-FolderName $p.Value.Settings.ProfileUUID)] = "$($names[$key]) > $label [$(Get-Position $p.Name)]"
            }
          }
        }
      }
      $list = foreach ($key in $pages.Keys) {
        @{ key=$key; file=$pages[$key].file; page=$(if ($names[$key]) { $names[$key] } else { 'Other page' }); actions=$pages[$key].actions }
      }
      @{ id=$folder.FullName; device=[string]$top.Device.UUID; model=[string]$top.Device.Model; name=$top.Name; pages=@($list) }
    }
  }
}
function Get-Position($pos) { $c,$r = $pos -split ','; "Row $([int]$r + 1), Col $([int]$c + 1)" }
# ---- Which Stream Decks are used for Elite ----
$deckFile = "$env:APPDATA\EliteBinds\decks.json"
function Get-DeckName($profile) {
  $model = switch -Wildcard ($profile.model) { '20GBA*' { 'Stream Deck MK.2' } '20GAT*' { 'Stream Deck XL' } default { "Model $($profile.model)" } }
  "$model, ID $(($profile.device -split '/')[-1].TrimEnd(']'))"
}
function Select-Decks {
  $decks = @($script:allProfiles | Group-Object { $_.device })
  $d = New-Object Windows.Forms.Form
  $d.Text = 'Tick the Stream Decks you use for Elite'; $d.Size = '620,300'; $d.StartPosition = 'CenterParent'
  $list = New-Object Windows.Forms.CheckedListBox
  $list.Dock = 'Fill'; $list.CheckOnClick = $true; $list.HorizontalScrollbar = $true
  foreach ($g in $decks) {
    $label = "$(Get-DeckName $g.Group[0]) - profiles: $(($g.Group | ForEach-Object { $_.name }) -join ', ')"
    [void]$list.Items.Add($label, ($script:decks -contains $g.Name))
  }
  $ok = New-Object Windows.Forms.Button
  $ok.Text = 'Use ticked decks'; $ok.Dock = 'Bottom'; $ok.DialogResult = 'OK'
  $d.Controls.AddRange(@($list, $ok))
  if ($d.ShowDialog() -ne 'OK' -or $list.CheckedIndices.Count -eq 0) { return }
  $script:decks = @($list.CheckedIndices | ForEach-Object { $decks[$_].Name })
  New-Item -ItemType Directory -Force (Split-Path $deckFile) | Out-Null
  Save-Text $deckFile (ConvertTo-Json @($script:decks))
}
function Update-ProfileList {
  $script:profiles = @($script:allProfiles | Where-Object { $script:decks -contains $_.device })
  if (!$script:profiles) { $script:profiles = $script:allProfiles }
  $script:pick.Items.Clear()
  [void]$script:pick.Items.Add('All profiles on chosen decks')
  foreach ($x in $script:profiles) { [void]$script:pick.Items.Add("$($x.name) ($(Get-DeckName $x))") }
  $script:pick.SelectedIndex = 0
}

# ---- Folder map: which button opens which ----
function Add-PageNodes($nodes, $profile, $page, $seen) {
  $seen[$page.key] = $true
  $sorted = @($page.actions.PSObject.Properties) | Where-Object { $_ } | Sort-Object { [int]($_.Name -split ',')[1] }, { [int]($_.Name -split ',')[0] }
  foreach ($p in $sorted) {
    $found = @($script:slots["$($page.file)|$($p.Name)"] | Where-Object { $_ })
    $title = if ($found) { [string]$found[0].Cells['Title'].Value } else { [string]$p.Value.Name }
    $text = "$(Get-Position $p.Name): $title"
    $opens = $null
    if ($p.Value.UUID -eq 'com.elgato.streamdeck.profile.openchild' -and $p.Value.Settings.ProfileUUID) {
      $key = Get-FolderName $p.Value.Settings.ProfileUUID
      $opens = $profile.pages | Where-Object { $_.key -eq $key } | Select-Object -First 1
      $text += '  [opens folder]'
    } elseif ($p.Value.UUID -eq 'com.elgato.streamdeck.profile.backtoparent') {
      $text += '  [back]'
    } else {
      $links = @($found | Where-Object { $_.Cells['Control'].Value } | ForEach-Object { "$($_.Cells['Control'].Value) ($($_.Cells['Status'].Value))" })
      if ($links) { $text += "  ->  $($links -join ', then ')" }
    }
    $node = $nodes.Add($text)
    if ($opens -and !$seen[$opens.key]) { Add-PageNodes $node.Nodes $profile $opens $seen }
  }
}
function Show-Map($chosen) {
  $script:slots = @{}
  foreach ($r in $script:sg.Rows) { $k = ($r.Tag.id -split '\|')[0..1] -join '|'; $script:slots[$k] = @($script:slots[$k]) + $r }
  $script:tv.BeginUpdate()
  $script:tv.Nodes.Clear()
  foreach ($profile in $chosen) {
    $root = $script:tv.Nodes.Add("$($profile.name) ($(Get-DeckName $profile))")
    $seen = @{}
    foreach ($pg in $profile.pages | Where-Object { $_.page -match '^Page \d+$' } | Sort-Object { [int]($_.page -replace '\D') }) {
      Add-PageNodes $root.Nodes.Add($pg.page).Nodes $profile $pg $seen
    }
    foreach ($pg in $profile.pages) {
      if (!$seen[$pg.key]) { Add-PageNodes $root.Nodes.Add("Not reached from a page: $($pg.page)").Nodes $profile $pg $seen }
    }
    $root.Expand()
    foreach ($n in $root.Nodes) { $n.Expand() }
  }
  $script:tv.EndUpdate()
}

function Show-View {
  if ($script:pick.SelectedIndex -lt 0) { return }
  $chosen = @(if ($script:pick.SelectedIndex -eq 0) { $script:profiles } else { $script:profiles[$script:pick.SelectedIndex - 1] })
  $script:sg.CurrentCell = $null
  $files = @($chosen | ForEach-Object { $_.pages } | ForEach-Object { $_.file })
  foreach ($r in $script:sg.Rows) { $r.Visible = $files -contains ($r.Tag.id -split '\|')[0] }
  $script:sg.Columns['Profile'].Visible = $script:pick.SelectedIndex -eq 0
  $mode = $script:view.SelectedIndex
  $script:sg.Visible = $mode -eq 0; $script:ug.Visible = $mode -in 1,2; $script:tv.Visible = $mode -eq 3
  if ($mode -eq 0) { return }
  if ($mode -eq 3) { Show-Map $chosen; return }
  $t = New-Object Data.DataTable
  if ($mode -eq 1) {
    foreach ($c in 'Profile','Page','Empty button') { [void]$t.Columns.Add($c) }
    foreach ($profile in $chosen) {
    $all = @($profile.pages | ForEach-Object { $_.actions.PSObject.Properties.Name })
    $cols = ($all | ForEach-Object { [int]($_ -split ',')[0] } | Measure-Object -Maximum).Maximum
    $lines = ($all | ForEach-Object { [int]($_ -split ',')[1] } | Measure-Object -Maximum).Maximum
    foreach ($pg in $profile.pages | Sort-Object { $_.page }) {
      foreach ($r in 0..$lines) { foreach ($c in 0..$cols) {
        if (!$pg.actions."$c,$r") { [void]$t.Rows.Add($profile.name, $pg.page, (Get-Position "$c,$r")) }
      } }
    }
    }
  } else {
    foreach ($c in 'Location in Elite','Control not found on this profile','Bound to') { [void]$t.Columns.Add($c) }
    $used = @($script:sg.Rows | Where-Object { $files -contains ($_.Tag.id -split '\|')[0] } | ForEach-Object { [string]$_.Cells['Control'].Value })
    $where = Get-Locations $script:file; $b = Read-Binds $script:file
    foreach ($k in $b.Keys) { if ($used -notcontains $k) { [void]$t.Rows.Add($where[$k], $k, $b[$k]) } }
  }
  $script:ug.DataSource = $t.DefaultView
}

# Refresh closes the window and builds it again from the files on disk
function Show-StreamDeck {
  $script:lastPick = 0; $script:lastView = 0
  do { $script:reload = $false; Show-DeckWindow } while ($script:reload)
}
function Show-DeckWindow {
  if (!(Need-File)) { return }
  $script:xml = New-Object Xml.XmlDocument
  $xml.PreserveWhitespace = $true; $xml.Load($script:file)
  $controls = @($xml.DocumentElement.ChildNodes | Where-Object { $_.SelectSingleNode('Primary|Secondary') } | ForEach-Object { $_.Name })
  $script:links = @{}
  if (Test-Path -LiteralPath $linkFile) { (Get-Content -LiteralPath $linkFile -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $links[$_.Name] = $_.Value } }

  $f = New-Object Windows.Forms.Form
  $f.Text = 'Stream Deck hotkey buttons'; $f.Size = '1100,550'
  $script:sg = New-Object Windows.Forms.DataGridView
  $sg.Dock = 'Fill'; $sg.AllowUserToAddRows = $false; $sg.RowHeadersVisible = $false; $sg.AutoSizeColumnsMode = 'Fill'
  foreach ($c in 'Profile','Button','Sends','Control','Status') {
    $col = if ($c -eq 'Control') { New-Object Windows.Forms.DataGridViewComboBoxColumn } else { New-Object Windows.Forms.DataGridViewTextBoxColumn }
    $col.Name = $c; $col.HeaderText = $c; $col.ReadOnly = $c -ne 'Control'
    if ($c -eq 'Control') { $col.Items.AddRange([object[]](@('') + $controls)) }
    [void]$sg.Columns.Add($col)
  }
  $rows = @()
  foreach ($root in 'ProfilesV3','ProfilesV2') {
    $dir = "$env:APPDATA\Elgato\StreamDeck\$root"
    if (!(Test-Path -LiteralPath $dir)) { continue }
    foreach ($file in Get-ChildItem -LiteralPath $dir -Recurse -Filter manifest.json) {
      $json = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
      $top = $file.FullName -replace '(\.sdProfile)\\.*$', '$1\manifest.json'
      $profileName = (Get-Content -LiteralPath $top -Raw -Encoding UTF8 | ConvertFrom-Json).Name
      $n = -1
      foreach ($hit in @(Find-Hotkeys $json '')) {
        $n++
        $keys = @(Get-ButtonKeys $hit[1].Settings.Hotkeys[0])
        if ((Get-Code $hit[1].Settings.Hotkeys[0]) -lt 0 -or !$keys[-1] -or $keys[-1] -notlike 'Key_*') { continue }
        $title = [string](@($hit[1].States)[0].Title) -replace '\s+', ' '
        $rows += @{ file=$file.FullName; n=$n; keys=$keys; title=$title; profile=$profileName; id="$($file.FullName)|$($hit[0])|$n" }
      }
    }
  }
  foreach ($b in $rows) {
    $link = $links[$b.id]
    if (!$link) {
      $plain = $b.title -replace '[^A-Za-z0-9]'
      $guess = $map | Where-Object { $plain -and ($_[0] -replace '[^A-Za-z0-9]') -eq $plain } | Select-Object -First 1
      $link = if ($guess) { ($guess[1] -split ',')[0] } else { @($controls | Where-Object { $plain -and ($_ -replace '_') -eq $plain })[0] }
    }
    if (!$link) { $link = @($controls | Where-Object { $c = $_; @(Get-Sets $c) | Where-Object { Same $_ $b.keys } })[0] }
    if ($controls -notcontains $link) { $link = '' }
    $i = $sg.Rows.Add([object[]]@($b.profile, "$($b.title) ($(($b.id -split '\|')[1]))", ($b.keys -join ' + '), [string]$link, ''))
    $sg.Rows[$i].Tag = $b
    Set-Status $sg.Rows[$i]
  }
  foreach ($root in 'ProfilesV3','ProfilesV2') {
    $dir = "$env:APPDATA\Elgato\StreamDeck\$root"
    if (!(Test-Path -LiteralPath $dir)) { continue }
    foreach ($file in Get-ChildItem -LiteralPath $dir -Recurse -Filter manifest.json) {
      $json = Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
      $top = $file.FullName -replace '(\.sdProfile)\\.*$', '$1\manifest.json'
      $profileName = (Get-Content -LiteralPath $top -Raw -Encoding UTF8 | ConvertFrom-Json).Name
      foreach ($hit in @(Find-Plugin $json '')) {
        $function = [string]$hit[1].Settings.function
        $link = [string](@($controls | Where-Object { $_ -eq $function })[0])
        $title = [string](@($hit[1].States)[0].Title) -replace '\s+', ' '
        $i = $sg.Rows.Add([object[]]@($profileName, "$title ($($hit[0]))", "Plugin: $function", $link, ''))
        $sg.Rows[$i].Tag = @{ plugin=$true; id="$($file.FullName)|$($hit[0])|plugin"; keys=@() }
        $sg.Rows[$i].Cells['Control'].ReadOnly = $true
        Set-Status $sg.Rows[$i]
      }
    }
  }
  $script:allProfiles = @(Get-Inventory)
  if (!$allProfiles) { throw 'No Stream Deck profiles found.' }
  $profiles = $allProfiles
  $script:decks = @()
  if (Test-Path -LiteralPath $deckFile) { $script:decks = @(Get-Content -LiteralPath $deckFile -Raw | ConvertFrom-Json | ForEach-Object { $_ }) }
  else { Select-Decks }
  foreach ($c in 'Page','Title') { $i = $sg.Columns.Add($c, $c); $sg.Columns[$i].ReadOnly = $true }
  $sg.Columns['Profile'].Visible = $false
  $sg.Columns['Page'].DisplayIndex = 0; $sg.Columns['Button'].DisplayIndex = 1; $sg.Columns['Title'].DisplayIndex = 2
  $byslot = @{}
  foreach ($r in $sg.Rows) { $k = ($r.Tag.id -split '\|')[0..1] -join '|'; $byslot[$k] = @($byslot[$k]) + $r }
  foreach ($profile in $profiles) {
    foreach ($pg in $profile.pages) {
      foreach ($p in @($pg.actions.PSObject.Properties)) {
        if (!$p) { continue }
        $a = $p.Value
        $title = [string]@($a.States)[0].Title -replace '\s+', ' '
        if (!$title) { $title = [string]$a.Settings.payload.title -replace '\s+', ' ' }
        if (!$title) { $title = if ($a.Settings.function) { "($($a.Settings.function))" } else { "(no title: $($a.Name))" } }
        $mine = @($byslot["$($pg.file)|$($p.Name)"] | Where-Object { $_ })
        if (!$mine) {
          $i = $sg.Rows.Add([object[]]@($profile.name, '', [string]$a.Name, '', ''))
          $sg.Rows[$i].Tag = @{ other=$true; id="$($pg.file)|$($p.Name)|other"; keys=@() }
          $sg.Rows[$i].Cells['Control'].ReadOnly = $true
          Set-Status $sg.Rows[$i]
          $mine = @($sg.Rows[$i])
        }
        foreach ($r in $mine) {
          $r.Cells['Page'].Value = $pg.page; $r.Cells['Title'].Value = $title
          $r.Cells['Button'].Value = Get-Position $p.Name
        }
      }
    }
  }
  $sg.Sort($sg.Columns['Page'], 'Ascending')
  $script:ug = New-Object Windows.Forms.DataGridView
  $ug.Dock = 'Fill'; $ug.ReadOnly = $true; $ug.AllowUserToAddRows = $false; $ug.RowHeadersVisible = $false; $ug.AutoSizeColumnsMode = 'Fill'; $ug.Visible = $false
  $script:tv = New-Object Windows.Forms.TreeView
  $tv.Dock = 'Fill'; $tv.Visible = $false
  $head = New-Object Windows.Forms.FlowLayoutPanel
  $head.Dock = 'Top'; $head.AutoSize = $true
  $script:pick = New-Object Windows.Forms.ComboBox
  $pick.DropDownStyle = 'DropDownList'; $pick.Width = 420
  $script:view = New-Object Windows.Forms.ComboBox
  $view.DropDownStyle = 'DropDownList'; $view.Width = 260
  $view.Items.AddRange([object[]]@('Buttons that are set up', 'Empty buttons', 'Elite controls not on this profile', 'Folder map (how buttons link)'))
  $deckButton = New-Object Windows.Forms.Button
  $deckButton.Text = 'Choose decks'; $deckButton.AutoSize = $true
  $deckButton.Add_Click({ try { Select-Decks; Update-ProfileList; Show-View } catch { [void][Windows.Forms.MessageBox]::Show("$_") } })
  $head.Controls.AddRange(@($deckButton, $pick, $view))
  $view.SelectedIndex = $script:lastView; Update-ProfileList
  if ($script:lastPick -lt $pick.Items.Count) { $pick.SelectedIndex = $script:lastPick }
  $refresh = New-Object Windows.Forms.Button
  $refresh.Text = 'Refresh'; $refresh.AutoSize = $true
  $refresh.Add_Click({
    $script:lastPick = $script:pick.SelectedIndex; $script:lastView = $script:view.SelectedIndex
    $script:reload = $true; $this.FindForm().Close()
  })
  $head.Controls.Add($refresh)
  $pick.Add_SelectedIndexChanged({ Show-View })
  $view.Add_SelectedIndexChanged({ Show-View })
  $f.Add_Shown({ Show-View })
  $sg.Add_CurrentCellDirtyStateChanged({ if ($script:sg.IsCurrentCellDirty) { [void]$script:sg.CommitEdit('CurrentCellChange') } })
  $sg.Add_CellValueChanged({
    if ($_.RowIndex -lt 0 -or $script:sg.Columns[$_.ColumnIndex].Name -ne 'Control') { return }
    $r = $script:sg.Rows[$_.RowIndex]
    $script:links[$r.Tag.id] = [string]$r.Cells['Control'].Value
    New-Item -ItemType Directory -Force (Split-Path $linkFile) | Out-Null
    Save-Text $linkFile (ConvertTo-Json $script:links)
    Set-Status $r
  })
  $p = New-Object Windows.Forms.FlowLayoutPanel
  $p.Dock = 'Bottom'; $p.Height = 40
  foreach ($item in @(@('Update button to match Elite',{Update-Button}), @('Change Elite to match button',{Update-Elite}))) {
    $btn = New-Object Windows.Forms.Button
    $btn.Text = $item[0]; $btn.AutoSize = $true; $btn.Tag = $item[1]
    $btn.Add_Click({ try { & $this.Tag } catch { [void][Windows.Forms.MessageBox]::Show("$_") } })
    $p.Controls.Add($btn)
  }
  $f.Controls.AddRange(@($sg, $ug, $tv, $head, $p))
  [void]$f.ShowDialog($form)
}

# ---- .bak copies ----
$bakCfg = "$env:APPDATA\EliteBinds\bakfolder.txt"
function Save-Bak($path) {
  $dir = Split-Path $path
  if (Test-Path -LiteralPath $bakCfg) { $dir = Get-Content -LiteralPath $bakCfg -Encoding UTF8 }
  if (!(Test-Path -LiteralPath $dir)) { throw "Backup folder not found: $dir. Nothing was changed. Choose it again with 'Set .bak folder (binds + Stream Deck)'." }
  $name = Split-Path $path -Leaf
  # Stream Deck files are all called manifest.json, so add the folder name
  if ($name -eq 'manifest.json') { $name = "$(Split-Path (Split-Path $path) -Leaf)_$name" }
  $copy = Join-Path $dir "$name.$(Get-Date -Format 'yyyyMMdd-HHmmss-fff').bak"
  Copy-Item -LiteralPath $path -Destination $copy
  $copy
}
function Set-BakFolder {
  $d = New-Object Windows.Forms.FolderBrowserDialog
  $d.Description = 'Choose where .bak files are saved'
  if (Test-Path -LiteralPath $bakCfg) { $d.SelectedPath = Get-Content -LiteralPath $bakCfg -Encoding UTF8 }
  if ($d.ShowDialog() -ne 'OK') { return }
  New-Item -ItemType Directory -Force (Split-Path $bakCfg) | Out-Null
  Set-Content -LiteralPath $bakCfg $d.SelectedPath -Encoding UTF8
}
function Backup-Now {
  if (!(Need-File)) { return }
  $copy = Save-Bak $script:file
  [void][Windows.Forms.MessageBox]::Show("Saved`n$copy")
}

# ---- Conflicts: same input on two controls that are live at the same time ----
function Get-Modes($control, $where) {
  if ($control -like 'GalnetAudio*') { return 'Ship flight', 'SRV', 'On foot' }
  if ($control -like '*Humanoid*') { return 'On foot' }
  if ($control -like '*_Buggy' -or $where -like 'SRV >*') { return 'SRV' }
  if ($control -like '*_Landing' -or $control -like '*Landing' -and $where -like '*landing*') { return 'Ship landing overrides' }
  if ($where -like '*Alternate flight*') { if ($control -like '*Toggle') { return 'Ship flight' }; return 'Ship alternate flight' }
  if ($control -like 'CycleNextPanel' -or $control -like 'CyclePreviousPanel') { return 'Menus', 'Galaxy map' }
  switch -Wildcard ($where) {
    '*Full spectrum*' { return 'FSS scanner' }
    '*surface scanner*' { return 'Surface scanner' }
    '*Galaxy map' { return 'Galaxy map' }
    '*Interface mode' { return 'Menus' }
    '*Headlook*' { return 'Ship flight', 'SRV' }
    '*Camera suite' { if ($control -eq 'PhotoCameraToggle') { return 'Ship flight' }; return 'Camera' }
    '*Free camera' { return 'Camera' }
    '*Holo-me' { return 'Holo-me' }
    '*Store camera' { return 'Store' }
    default { return 'Ship flight' }
  }
}
function Get-Conflicts {
  $where = Get-Locations $script:file
  $seen = @{}
  foreach ($n in ([xml](Get-Content -LiteralPath $script:file -Raw)).DocumentElement.ChildNodes) {
    foreach ($s in @($n.ChildNodes | Where-Object { $_.Name -in 'Primary','Secondary','Binding' })) {
      if (!$s.Key -or $s.Device -eq '{NoDevice}') { continue }
      $mods = @($s.ChildNodes | Where-Object { $_.Name -eq 'Modifier' } | ForEach-Object { "$($_.Key) [$($_.Device)]" } | Sort-Object)
      $combo = (@($mods) + "$($s.Key) [$($s.Device)]") -join ' + '
      foreach ($mode in Get-Modes $n.Name $where[$n.Name]) {
        $k = "$mode|$combo"
        if (!$seen[$k]) { $seen[$k] = @() }
        if ($seen[$k] -notcontains $n.Name) { $seen[$k] += $n.Name }
      }
    }
  }
  foreach ($k in $seen.Keys | Sort-Object) {
    if ($seen[$k].Count -lt 2) { continue }
    $mode, $combo = $k -split '\|', 2
    foreach ($c in $seen[$k]) { ,@($mode, $combo, $c, $where[$c]) }
  }
}
function Update-Conflicts {
  $t = New-Object Data.DataTable 'Conflicts'
  foreach ($c in 'Mode','Input','Control','Location in Elite') { [void]$t.Columns.Add($c) }
  $rows = @(Get-Conflicts)
  foreach ($r in $rows) { [void]$t.Rows.Add([object[]]$r) }
  $script:cg.DataSource = $t.DefaultView
  $groups = @($rows | ForEach-Object { "$($_[0])|$($_[1])" } | Select-Object -Unique).Count
  $script:cw.Text = if ($rows) { "Conflicts: $groups - double-click a control to change it" } else { 'No conflicts found' }
}
function Edit-Conflict {
  $grid = $script:cg   # Edit-Binding works on this grid
  Edit-Binding
  Update-Conflicts
}
function Show-Conflicts {
  if (!(Need-File)) { return }
  $script:cw = New-Object Windows.Forms.Form
  $cw.Size = '950,550'; $cw.StartPosition = 'CenterParent'
  $script:cg = New-Object Windows.Forms.DataGridView
  $cg.Dock = 'Fill'; $cg.ReadOnly = $true; $cg.AllowUserToAddRows = $false; $cg.RowHeadersVisible = $false
  $cg.AutoSizeColumnsMode = 'Fill'; $cg.SelectionMode = 'FullRowSelect'
  $change = New-Object Windows.Forms.Button
  $change.Text = 'Change selected bind'; $change.Dock = 'Bottom'; $change.Height = 34
  $change.Add_Click({ try { Edit-Conflict } catch { [void][Windows.Forms.MessageBox]::Show("$_") } })
  $cg.Add_CellDoubleClick({ if ($_.RowIndex -ge 0) { try { Edit-Conflict } catch { [void][Windows.Forms.MessageBox]::Show("$_") } } })
  $cw.Controls.AddRange(@($cg, $change))
  Update-Conflicts
  [void]$cw.ShowDialog($form)
  $b = Read-Binds $script:file
  Show-Rows 'Control','Bound to' @($b.Keys | ForEach-Object { ,@($_, $b[$_]) })
}

$form = New-Object Windows.Forms.Form
$form.Text = 'Elite Binds'; $form.Size = '950,600'; $form.StartPosition = 'CenterScreen'
$grid = New-Object Windows.Forms.DataGridView
$grid.Dock = 'Fill'; $grid.ReadOnly = $true; $grid.AllowUserToAddRows = $false
$grid.AutoSizeColumnsMode = 'Fill'; $grid.RowHeadersVisible = $false
$bar = New-Object Windows.Forms.FlowLayoutPanel
$bar.Dock = 'Top'; $bar.AutoSize = $true
foreach ($item in @(@('Open',{Open-File}), @('Edit selected',{Edit-Binding}), @('Back up all',{Backup}), @('Make binds .bak now',{Backup-Now}), @('Set .bak folder (binds + Stream Deck)',{Set-BakFolder}), @('Compare',{Compare-Files}), @('Check VoiceAttack',{Check-Report}), @('Conflicts',{Show-Conflicts}), @('Stream Deck',{Show-StreamDeck}))) {
  $btn = New-Object Windows.Forms.Button
  $btn.Text = $item[0]; $btn.AutoSize = $true; $btn.Tag = $item[1]
  $btn.Add_Click({ try { & $this.Tag } catch { [void][Windows.Forms.MessageBox]::Show("$_") } })
  $bar.Controls.Add($btn)
}
$label = New-Object Windows.Forms.Label
$label.Text = 'Search:'; $label.AutoSize = $true; $label.Margin = '12,8,0,0'
$search = New-Object Windows.Forms.TextBox
$search.Width = 220
$search.Add_TextChanged({
  $v = $grid.DataSource; if (!$v) { return }
  $q = $search.Text -replace "[\[\]\*%']", ''
  $v.RowFilter = if ($q) { ($v.Table.Columns | ForEach-Object { "[$($_.ColumnName -replace '\]','\]')] LIKE '*$q*'" }) -join ' OR ' } else { '' }
})
$bar.Controls.AddRange(@($label, $search))
$form.Controls.AddRange(@($grid, $bar))
$grid.Add_CellDoubleClick({ if ($_.RowIndex -ge 0) { try { Edit-Binding } catch { [void][Windows.Forms.MessageBox]::Show("$_") } } })
[void]$form.ShowDialog()
