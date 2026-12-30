# lee (solo lee) las letras visibles de la ventana de Windows Terminal que le digan; contesta en base64. Todo local.
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
$A=[Windows.Automation.AutomationElement]; $h0=''; $c=$null
while($null -ne ($h=[Console]::In.ReadLine())){
 $x=''
 try{
  if($h -ne $h0 -or $null -eq $c -or $c.Current.IsOffscreen){ $h0=$h; $w=$A::FromHandle([IntPtr][long]$h); $c=$w.FindFirst('Descendants',(New-Object Windows.Automation.PropertyCondition($A::ClassNameProperty,'TermControl'))) }
  $x=($c.GetCurrentPattern([Windows.Automation.TextPattern]::Pattern).GetVisibleRanges() | % { $_.GetText(-1) }) -join "`n"
 }catch{ $c=$null }
 [Console]::Out.WriteLine([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($x))); [Console]::Out.Flush()
}
