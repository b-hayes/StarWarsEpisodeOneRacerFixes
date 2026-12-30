# Brad's Fix for SWE1 Racer - launcher window, opened by setup.bat.
#   launcher.ps1 [game command...]          open the window; Play runs the command if given
#   launcher.ps1 /apply <width> <height>    save the display settings (needs admin)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$exe = Join-Path $root 'SWEP1RCR.EXE'
$gameCommand = $args
$activeMap = Join-Path $root 'data\config\current\current_control.map'
$layersKey = 'HKCU:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
$compatFlags = '~ DISABLEDXMAXIMIZEDWINDOWEDMODE HIGHDPIAWARE WIN7RTM DWM8And16BitMitigation DISABLETHEMES DISABLEDWM'
$gameKey = @(
    'HKLM:\SOFTWARE\WOW6432Node\LucasArts Entertainment Company LLC\Star Wars: Episode I Racer\v1.0'
    'HKLM:\SOFTWARE\LucasArts Entertainment Company LLC\Star Wars: Episode I Racer\v1.0'
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

if ($args.Count -eq 3 -and $args[0] -eq '/apply') {
    $values = @{ 'Display Width' = [int]$args[1]; 'Display Height' = [int]$args[2]; 'FullScreen' = 0; 'Fix Flicker' = 1 }
    foreach ($name in $values.Keys) {
        New-ItemProperty -LiteralPath $gameKey -Name $name -Value $values[$name] -PropertyType DWord -Force | Out-Null
    }
    exit
}

function Get-Display {
    if (-not $gameKey) { return $null }
    $saved = Get-ItemProperty -LiteralPath $gameKey
    [pscustomobject]@{ Size = "$($saved.'Display Width')x$($saved.'Display Height')"; FullScreen = $saved.FullScreen }
}

function Test-SameFile([string]$a, [string]$b) {
    if (-not (Test-Path -LiteralPath $a) -or -not (Test-Path -LiteralPath $b)) { return $false }
    (Get-FileHash -LiteralPath $a).Hash -eq (Get-FileHash -LiteralPath $b).Hash
}

# The game's own ddraw.dll is kept as ddraw_orig.dll. The fix contains that name,
# which is how it is told apart from the original.
function Install-4kFix {
    $fix = Join-Path $root 'ddraw_4k.dll'
    $live = Join-Path $root 'ddraw.dll'
    $original = Join-Path $root 'ddraw_orig.dll'
    if (-not (Test-Path -LiteralPath $fix) -or -not (Test-Path -LiteralPath $live)) { return }

    $isFix = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($live)).Contains('ddraw_orig.dll')
    if (-not $isFix) { Copy-Item -LiteralPath $live -Destination $original -Force }
    if (-not (Test-Path -LiteralPath $original)) { throw 'ddraw_orig.dll is missing. Verify the game files, then try again.' }
    if (-not (Test-SameFile $fix $live)) { Copy-Item -LiteralPath $fix -Destination $live -Force }
}

function Install-Bindings([string]$map) {
    if (-not $map) { return }
    $source = Join-Path $root $map
    if (Test-SameFile $source $activeMap) { return }
    New-Item -ItemType Directory -Force (Split-Path $activeMap) | Out-Null
    if (Test-Path -LiteralPath $activeMap) { Copy-Item -LiteralPath $activeMap -Destination "$activeMap.bak" -Force }
    Copy-Item -LiteralPath $source -Destination $activeMap -Force
}

# Only asks for admin when something has to change.
function Save-Display([string]$size) {
    if (-not $gameKey -or -not $size) { return }
    $current = Get-Display
    if ($current.Size -eq $size -and $current.FullScreen -eq 0) { return }

    $width, $height = $size.Split('x')
    $arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" /apply $width $height"
    try { Start-Process powershell -ArgumentList $arguments -Verb RunAs -WindowStyle Hidden -Wait }
    catch { throw 'The resolution was not saved. It needs admin, so choose Yes when Windows asks.' }
    if ((Get-Display).Size -ne $size) { throw 'The resolution could not be saved.' }
}

function Save-CompatFlags {
    if (-not (Test-Path -LiteralPath $layersKey)) { New-Item -Path $layersKey -Force | Out-Null }
    New-ItemProperty -LiteralPath $layersKey -Name $exe -Value $compatFlags -PropertyType String -Force | Out-Null
}

function Start-Game {
    if ($gameCommand.Count -gt 0) {
        $rest = @($gameCommand | Select-Object -Skip 1 | ForEach-Object { if ($_ -match '\s') { "`"$_`"" } else { "$_" } })
        $launch = @{ FilePath = $gameCommand[0]; WorkingDirectory = $root }
        if ($rest.Count) { $launch.ArgumentList = $rest }
        Start-Process @launch
        return
    }
    # The Steam copy has to be started through Steam.
    if ($root -like '*\steamapps\common\*') { Start-Process 'steam://rungameid/808910'; return }
    Start-Process -FilePath $exe -WorkingDirectory $root
}

Add-Type -AssemblyName PresentationFramework

if (-not (Test-Path -LiteralPath $exe)) {
    [Windows.MessageBox]::Show("SWEP1RCR.EXE was not found in:`n$root`n`nExtract all the files from the zip into the game folder.", "Brad's Fix for SWE1 Racer") | Out-Null
    exit 1
}

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Brad's Fix for SWE1 Racer" Width="960" SizeToContent="Height" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" Background="#14161A" Foreground="#E8E4DC"
        FontFamily="Segoe UI" FontSize="15" UseLayoutRounding="True">
  <Window.Resources>
    <Style TargetType="ComboBoxItem">
      <Setter Property="Padding" Value="12,8"/>
      <Setter Property="Foreground" Value="#E8E4DC"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBoxItem">
            <Border x:Name="row" Padding="{TemplateBinding Padding}" Background="Transparent"><ContentPresenter/></Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="row" Property="Background" Value="#3A3F4A"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ComboBox">
      <Setter Property="Height" Value="42"/>
      <Setter Property="Foreground" Value="#E8E4DC"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ComboBox">
            <Grid>
              <ToggleButton Focusable="False" ClickMode="Press"
                            IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
                <ToggleButton.Template>
                  <ControlTemplate TargetType="ToggleButton">
                    <Border x:Name="box" Background="#23262D" BorderBrush="#4A505C" BorderThickness="1" CornerRadius="4">
                      <Path Data="M0,0 L5,5 L10,0" Stroke="#E8E4DC" StrokeThickness="1.5" HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,14,0"/>
                    </Border>
                    <ControlTemplate.Triggers>
                      <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="box" Property="BorderBrush" Value="#F2B632"/></Trigger>
                    </ControlTemplate.Triggers>
                  </ControlTemplate>
                </ToggleButton.Template>
              </ToggleButton>
              <ContentPresenter Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" ContentTemplateSelector="{TemplateBinding ItemTemplateSelector}" IsHitTestVisible="False" Margin="13,0,34,0" VerticalAlignment="Center"/>
              <Popup x:Name="PART_Popup" IsOpen="{TemplateBinding IsDropDownOpen}" AllowsTransparency="True" Placement="Bottom">
                <Border Background="#23262D" BorderBrush="#4A505C" BorderThickness="1" CornerRadius="4" Margin="0,2,0,0"
                        MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}">
                  <ScrollViewer MaxHeight="360" VerticalScrollBarVisibility="Auto"><ItemsPresenter/></ScrollViewer>
                </Border>
              </Popup>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <StackPanel>
    <Image x:Name="Header" Stretch="Uniform"/>
    <Grid Margin="28,22,28,0">
      <Grid.ColumnDefinitions>
        <ColumnDefinition/><ColumnDefinition Width="24"/><ColumnDefinition/>
      </Grid.ColumnDefinitions>
      <StackPanel>
        <TextBlock Text="Controller" Margin="0,0,0,6"/>
        <ComboBox x:Name="Controller" AutomationProperties.Name="Controller" DisplayMemberPath="Name"/>
        <TextBlock x:Name="Bindings" Foreground="#A9ADB6" FontSize="13" Margin="0,8,0,0" MinHeight="72"/>
      </StackPanel>
      <StackPanel Grid.Column="2">
        <TextBlock Text="Resolution" Margin="0,0,0,6"/>
        <ComboBox x:Name="Resolution" AutomationProperties.Name="Resolution" DisplayMemberPath="Name"/>
        <TextBlock Text="Refresh rate follows your Windows display settings." Foreground="#A9ADB6" FontSize="13" Margin="0,8,0,0"/>
      </StackPanel>
    </Grid>
    <Button x:Name="Play" Content="PLAY" IsDefault="True" Margin="28,14,28,0" Height="60" FontSize="24" FontWeight="Bold" Foreground="#14161A" Cursor="Hand">
      <Button.Template>
        <ControlTemplate TargetType="Button">
          <Border x:Name="face" Background="#F2B632" CornerRadius="4"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="face" Property="Background" Value="#FFCB57"/></Trigger>
            <Trigger Property="IsEnabled" Value="False"><Setter TargetName="face" Property="Background" Value="#8A7440"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </Button.Template>
    </Button>
    <TextBlock x:Name="Status" Margin="28,12,28,20" TextWrapping="Wrap" TextAlignment="Center" Foreground="#A9ADB6"
               Text="Connect your controller before starting the game."/>
  </StackPanel>
</Window>
'@
$window = [Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xaml))
$header, $controller, $bindings, $resolution, $play, $status = 'Header', 'Controller', 'Bindings', 'Resolution', 'Play', 'Status' |
    ForEach-Object { $window.FindName($_) }

$image = Join-Path $root 'launcher.png'
if (Test-Path -LiteralPath $image) { $header.Source = [Windows.Media.Imaging.BitmapImage]::new([Uri]$image) }

function Show-Error([string]$message) {
    $status.Text = $message
    $status.Foreground = '#FF8A7A'
}

$configs = @(
    [pscustomobject]@{ Name = 'Config 1'; Map = 'config1_control.map'; Text = "Left stick: steer + pitch`nLeft trigger: pitch down   Right trigger: throttle`nRight stick: pitch + roll`nBoost: face button" }
    [pscustomobject]@{ Name = 'Config 2'; Map = 'config2_control.map'; Text = "Left stick: steer`nRight stick: pitch + roll`nLeft trigger: boost   Right trigger: throttle" }
) | Where-Object { Test-Path -LiteralPath (Join-Path $root $_.Map) }
# The first option is whatever the game has now. It has no Map, so it is never copied over.
$match = $configs | Where-Object { Test-SameFile (Join-Path $root $_.Map) $activeMap } | Select-Object -First 1
$active = if ($match) { [pscustomobject]@{ Name = "Current ($($match.Name))"; Map = $null; Text = $match.Text } }
    else { [pscustomobject]@{ Name = 'Current (custom)'; Map = $null; Text = 'Leaves your current bindings alone.' } }
$configs = @($active) + @($configs | Where-Object { $_ -ne $match })
$controller.ItemsSource = @($configs)
$controller.Add_SelectionChanged({ $bindings.Text = $controller.SelectedItem.Text })
$controller.SelectedItem = $active

$sizes = @(
    [pscustomobject]@{ Name = '640 x 480 (Vanilla)'; Size = '640x480' }
    [pscustomobject]@{ Name = '800 x 600 (Vanilla)'; Size = '800x600' }
    [pscustomobject]@{ Name = '1024 x 768 (Vanilla)'; Size = '1024x768' }
    [pscustomobject]@{ Name = '1280 x 720 (720p)'; Size = '1280x720' }
    [pscustomobject]@{ Name = '1920 x 1080 (1080p)'; Size = '1920x1080' }
    [pscustomobject]@{ Name = '2560 x 1440 (1440p)'; Size = '2560x1440' }
    [pscustomobject]@{ Name = '3440 x 1440 (Ultrawide)'; Size = '3440x1440' }
    [pscustomobject]@{ Name = '3840 x 2160 (4K)'; Size = '3840x2160' }
)
$saved = Get-Display
if ($saved.Size -match '^\d+x\d+$' -and $saved.Size -notin $sizes.Size) {
    $sizes = @([pscustomobject]@{ Name = $saved.Size.Replace('x', ' x '); Size = $saved.Size }) + $sizes
}
$resolution.ItemsSource = $sizes
$resolution.SelectedItem = $sizes | Where-Object { $_.Size -eq $saved.Size } | Select-Object -First 1
if (-not $gameKey) {
    $resolution.IsEnabled = $false
    Show-Error 'Start the game once, then reopen this window to set the resolution.'
}

$missing = 'dinput.dll', 'ddraw_4k.dll', 'config1_control.map', 'config2_control.map' | Where-Object { -not (Test-Path -LiteralPath (Join-Path $root $_)) }
if ($missing) { Show-Error "Missing from the game folder: $($missing -join ', '). Extract all the files from the zip." }

$play.Add_Click({
    $play.IsEnabled = $false
    try {
        Install-4kFix
        Install-Bindings $controller.SelectedItem.Map
        Save-Display $resolution.SelectedItem.Size
        Save-CompatFlags
        Start-Game
        $window.Close()
    }
    catch {
        Show-Error $_.Exception.Message
        $play.IsEnabled = $true
    }
})
$window.Add_ContentRendered({ $window.Activate() | Out-Null; $play.Focus() | Out-Null })
$window.ShowDialog() | Out-Null
