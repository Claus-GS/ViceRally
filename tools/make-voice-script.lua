-- Writes mod/make-voice.ps1, the script that makes the co-driver's voice on the player's PC, from the list of clips
-- the pace notes can ask for (mod/notes.lua). Run it from the repository's root after the notes' words change:
--   lua5.4 tools/make-voice-script.lua
package.path = "mod/?.lua;" .. package.path
local notes = require("notes")

local rows = {}
for _, c in ipairs(notes.clips()) do
  rows[#rows + 1] = ('  @("%s", "%s")'):format(c[1], c[2])
end

local text = ([[
# ViceRally: makes the co-driver's voice from a voice that is installed in Windows.
#
# Run it once, in the mod's folder (mods\scripts\vice-rally): right-click it and choose "Run with PowerShell".
# If Windows won't run scripts, open PowerShell in this folder and type:
#   powershell -ExecutionPolicy Bypass -File make-voice.ps1
# It writes one small sound file for every word of the pace notes (v-left-4.wav, v-crest.wav, ...) and voice.lua,
# which tells the mod they are there. Delete voice.lua to have the notes shown and not spoken.
#
#   -List            shows the voices Windows has, and stops
#   -Voice "name"    uses that voice (one of -List's names) and not Windows' own choice
#   -Rate 3          how fast it speaks, -10 to 10 (3 is brisk, as a co-driver is)
#
# A voice of your own works as well: record each word to a file with the same name (WAV, MP3 or FLAC), and list the
# names in voice.lua as this script does.
param(
  [string]$Voice = "",
  [int]$Rate = 3,
  [switch]$List
)
$ErrorActionPreference = "Stop"
$here = Split-Path -Parent $MyInvocation.MyCommand.Path

# The silence at both ends of a 16-bit mono WAV file is cut down to $keepMs, so the words follow each other closely.
function Trim-Wav([string]$path, [int]$keepMs) {
  $bytes = [System.IO.File]::ReadAllBytes($path)
  $pos = 12
  $dataAt = -1
  $dataLen = 0
  $rate = 22050
  while ($pos + 8 -le $bytes.Length) {
    $id = [System.Text.Encoding]::ASCII.GetString($bytes, $pos, 4)
    $len = [System.BitConverter]::ToInt32($bytes, $pos + 4)
    if ($id -eq "fmt ") { $rate = [System.BitConverter]::ToInt32($bytes, $pos + 12) }
    if ($id -eq "data") {
      $dataAt = $pos + 8
      $dataLen = [Math]::Min($len, $bytes.Length - $dataAt)
      break
    }
    $pos += 8 + $len + ($len %% 2)
  }
  if ($dataAt -lt 0) { return }
  $samples = [int][Math]::Floor($dataLen / 2)
  $quiet = 400
  $first = 0
  $last = $samples - 1
  while ($first -lt $samples -and [Math]::Abs([int][System.BitConverter]::ToInt16($bytes, $dataAt + 2 * $first)) -lt $quiet) { $first++ }
  if ($first -ge $samples) { return }
  while ($last -gt $first -and [Math]::Abs([int][System.BitConverter]::ToInt16($bytes, $dataAt + 2 * $last)) -lt $quiet) { $last-- }
  $keep = [int]($rate * $keepMs / 1000)
  $first = [Math]::Max(0, $first - $keep)
  $last = [Math]::Min($samples - 1, $last + $keep)
  $count = ($last - $first + 1) * 2
  $ms = New-Object System.IO.MemoryStream
  $w = New-Object System.IO.BinaryWriter($ms)
  $ascii = [System.Text.Encoding]::ASCII
  $w.Write($ascii.GetBytes("RIFF"))
  $w.Write([int](36 + $count))
  $w.Write($ascii.GetBytes("WAVE"))
  $w.Write($ascii.GetBytes("fmt "))
  $w.Write([int]16)
  $w.Write([int16]1)
  $w.Write([int16]1)
  $w.Write([int]$rate)
  $w.Write([int]($rate * 2))
  $w.Write([int16]2)
  $w.Write([int16]16)
  $w.Write($ascii.GetBytes("data"))
  $w.Write([int]$count)
  $w.Write($bytes, $dataAt + 2 * $first, $count)
  $w.Flush()
  [System.IO.File]::WriteAllBytes($path, $ms.ToArray())
}

# The name of each clip and the words it says.
$clips = @(
%s
)

if ($env:VICERALLY_VOICE_TEST -eq "1") { return }  # (the functions and the list only: for the mod's own tests)

Add-Type -AssemblyName System.Speech
$synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
if ($List) {
  $synth.GetInstalledVoices() | ForEach-Object { $_.VoiceInfo.Name }
  $synth.Dispose()
  return
}
if ($Voice -ne "") { $synth.SelectVoice($Voice) }
$synth.Rate = [Math]::Max(-10, [Math]::Min(10, $Rate))
$used = $synth.Voice.Name
$format = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(22050,
  [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)
$names = @()
foreach ($c in $clips) {
  $path = Join-Path $here ("v-" + $c[0] + ".wav")
  $synth.SetOutputToWaveFile($path, $format)
  $synth.Speak($c[1])
  $synth.SetOutputToNull()
  Trim-Wav $path 20
  $names += '"' + $c[0] + '"'
}
$synth.Dispose()

$lua = "-- The co-driver's voice: made by make-voice.ps1 with the voice " + $used + ".`r`n" +
  "-- Each name is a file v-<name>.wav in this folder. Delete this file to have the notes shown and not spoken.`r`n" +
  "return { ext = `"wav`", clips = { " + ($names -join ", ") + " } }`r`n"
[System.IO.File]::WriteAllText((Join-Path $here "voice.lua"), $lua, (New-Object System.Text.ASCIIEncoding))
Write-Host ("ViceRally: " + $clips.Count + " clips made with the voice " + $used + ". The mod loads them by itself.")
]]):format(table.concat(rows, ",\n"))

local f = assert(io.open("mod/make-voice.ps1", "wb"))
f:write((text:gsub("\n", "\r\n")))
f:close()
print("mod/make-voice.ps1: " .. #rows .. " clips")
