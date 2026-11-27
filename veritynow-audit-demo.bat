@echo off
setlocal
set "VN_SCRIPT=%~f0"
powershell.exe -NoProfile -Command "$s=[IO.File]::ReadAllText($env:VN_SCRIPT); Invoke-Expression ($s.Substring($s.LastIndexOf('# POWERSHELL PAYLOAD')+20))"
exit /b %errorlevel%
# POWERSHELL PAYLOAD
$ErrorActionPreference='Stop'


# Please change xxx.xxx.xxx.xxx to the provided IP
$base=if($env:BASE_URL){$env:BASE_URL.TrimEnd('/')}else{'http://xxx.xxx.xxx.xxx'}
$run=[guid]::NewGuid().ToString('N'); $workflow=$run; $root="/public-demo/concurrency/$run"

$tmp=Join-Path ([IO.Path]::GetTempPath()) "veritynow-$run"
New-Item -ItemType Directory $tmp | Out-Null
Set-Location $tmp

# Fail fast on an unexpected result.
function Check($ok,$message){if(!$ok){throw "FAIL: $message"}; Write-Host "PASS: $message"}
function JsonFile($name,$obj){$obj | ConvertTo-Json -Depth 20 -Compress | Set-Content -Encoding Ascii $name}

# All HTTP traffic uses curl.exe.
function Request($endpoint,$out,$argsList){
 $code=& curl.exe -sS --connect-timeout 10 --max-time 60 -o $out -w '%{http_code}' "$base/api/$endpoint" @argsList
 if($LASTEXITCODE -ne 0){throw "curl transport failure: $endpoint"}; return [int]$code
}
function ReadPath($endpoint,$path,$out){JsonFile 'read.json' @{path=$path}; Request $endpoint $out @('-H','Content-Type: application/json','--data-binary','@read.json')}
function WriteArgs($actor,$intent,$blob){@('-H',"X-Principal: $actor",'-H',"X-Correlation-Id: $run",'-H',"X-Workflow-Id: $workflow",'-H','X-Context-Name: public-demo','-F',"intent=<$intent;type=application/json",'-F',"blob=@$blob;type=application/json")}
function Section($title) {
    Write-Host "`n============================================================"
    Write-Host $title
    Write-Host "============================================================`n"
}

function Show($file) {
    Get-Content $file -Raw | ConvertFrom-Json | ConvertTo-Json -Depth 20 | Write-Host
    Write-Host ''
}

# Audit queries are independent GET requests. Preserve raw JSON for inspection.
function Audit($endpoint, $file, $title) {
    Section $title
    Check ((Request $endpoint $file @()) -eq 200) "audit HTTP response"
    $records = @(Get-Content $file -Raw | ConvertFrom-Json | Where-Object { $null -ne $_ })
    if ($records.Count -eq 0) { Write-Host '(No records returned)' }
    else {
        $records | Sort-Object timestamp | Select-Object principal,operation,transactionResult,path | Format-Table -AutoSize -Wrap | Out-Host
        Show $file
    }
    return $records
}

# Submit a transaction with explicit causal identifiers.
function Batch($actor,$corr,$txn,$op1,$op2,$file1,$file2,$out){
 JsonFile 'transactions.json' @(@{path=$p;blobRef='inventory';blobMimetype='application/json';operation=$op1},@{path=$q;blobRef='order';blobMimetype='application/json';operation=$op2})
 Request 'txn/processor' $out @('-H',"X-Principal: $actor",'-H',"X-Correlation-Id: $corr",'-H',"X-Workflow-Id: $workflow",'-H',"X-Transaction-Id: $txn",'-H','X-Context-Name: public-demo','-F','transactions=<transactions.json;type=application/json','-F',"inventory=@$file1;type=application/json",'-F',"order=@$file2;type=application/json")
}
try {
 Get-Command curl.exe -ErrorAction Stop | Out-Null
 Section "VerityNow - independent writers and causal audit"
 Write-Host "Server: $base`nPath: $root`nWorkflow ID: $workflow`nCorrelation ID: $run"

 # Create an isolated shared path.
 Section "1. Initialize shared state"
 $shared="$root/shared"; $p="$root/inventory/product-001"; $q="$root/orders/order-A"
 JsonFile 'init.json' @{value=0;writer='initializer'}
 JsonFile 'create.json' @{path=$shared;operation='CREATE?exactPath'}
 $code=Request 'processor' 'init.out' (WriteArgs 'initializer' 'create.json' 'init.json'); Show 'init.out'; Check ($code -eq 200) 'initial creation'
 Check ((ReadPath 'read/blob/content/latest/version' $shared 'latest.json') -eq 200) 'initial read'
 $v=Get-Content latest.json -Raw | ConvertFrom-Json; Check ($v.value -eq 0 -and $v.writer -eq 'initializer') 'initial content'

 # Start independent writers; simultaneous lock ownership is not guaranteed.
 Section '2. Concurrent writers'
 JsonFile 'update.json' @{path=$shared;operation='UPSERT?exactPath'}
 JsonFile 'a.json' @{value=1;writer='agent-A'}; JsonFile 'b.json' @{value=2;writer='agent-B'}
 $jobs=@(); foreach($a in @('A','B')){
  $jobs+=Start-Job -ArgumentList $tmp,$base,$run,$a -ScriptBlock {param($dir,$base,$run,$a) Set-Location $dir; $f=$a.ToLower(); $code=& curl.exe -sS --connect-timeout 10 --max-time 60 -o "$f.out" -w '%{http_code}' "$base/api/processor" -H "X-Principal: agent-$a" -H "X-Correlation-Id: $run" -H "X-Workflow-Id: $run" -H 'X-Context-Name: public-demo' -F 'intent=<update.json;type=application/json' -F "blob=@$f.json;type=application/json"; if($LASTEXITCODE -ne 0){throw 'curl failed'}; [int]$code }
 }
 $jobs | Wait-Job | Out-Null
 $as=Receive-Job $jobs[0] -ErrorAction Stop; $bs=Receive-Job $jobs[1] -ErrorAction Stop; $jobs | Remove-Job
 Write-Host "Agent A HTTP $as"; Show 'a.out'; Write-Host "Agent B HTTP $bs"; Show 'b.out'
 Check ($as -eq 200 -or $bs -eq 200) 'at least one writer succeeded'
 Check ((ReadPath 'read/blob/content/latest/version' $shared 'latest.json') -eq 200) 'read latest'
 $v=Get-Content latest.json -Raw | ConvertFrom-Json
 Check (($v.value -eq 1 -and $v.writer -eq 'agent-A' -and $as -eq 200) -or ($v.value -eq 2 -and $v.writer -eq 'agent-B' -and $bs -eq 200)) 'latest matches successful writer'

 # Inspect the committed history of one path.
 Section '3. Shared path history'
 Check ((ReadPath 'read/all/versions' $shared 'history.json') -eq 200) 'history read'; Show 'history.json'; $h=Get-Content history.json -Raw | ConvertFrom-Json; Check (@($h).Count -ge 2) 'history retained'
 Write-Host 'Concurrent requests do not establish deterministic lock contention.'

 # Publish two independent paths in one transaction.
 Section '4. Multi-path transaction'
 $commitTxn=[guid]::NewGuid().ToString()
 $rollbackTxn=[guid]::NewGuid().ToString()
 JsonFile 'inventory.json' @{quantity=0}; JsonFile 'order.json' @{status='accepted'}
 $code=Batch 'agent-A' $run $commitTxn 'CREATE?exactPath' 'CREATE?exactPath' 'inventory.json' 'order.json' 'batch.out'; Show 'batch.out'; Check ($code -eq 200) 'batch accepted'
 $b=Get-Content batch.out -Raw | ConvertFrom-Json; Check ($b.transactionCount -eq 2 -and $b.blobCount -eq 2 -and @($b.after).Count -eq 2) 'batch summary'
 foreach($item in @('inventory','order')){
  $path=if($item -eq 'inventory'){$p}else{$q}
  Check ((ReadPath 'read/latest/version' $path "$item.head.before") -eq 200) "$item HEAD read"
  Check ((ReadPath 'read/blob/content/latest/version' $path "$item.content.before") -eq 200) "$item content read"
  $v=Get-Content "$item.content.before" -Raw | ConvertFrom-Json
  if($item -eq 'inventory'){Check ($v.quantity -eq 0) 'inventory content'}else{Check ($v.status -eq 'accepted') 'order content'}
 }

 # Force an exception in operation two and compare committed state.
 Section '5. Controlled failure and HEAD preservation'
 JsonFile 'rollback.json' @{quantity=999}; JsonFile 'invalid.json' @{status='invalid-test'}
 $code=Batch 'agent-B' $run $rollbackTxn 'UPDATE' 'INVALID_DEMO_OPERATION' 'rollback.json' 'invalid.json' 'rollback.out'; Write-Host "Rollback HTTP $code"; Show 'rollback.out'; Check ($code -eq 500) 'expected failure response'
 foreach($item in @('inventory','order')){
  $path=if($item -eq 'inventory'){$p}else{$q}
  foreach($kind in @('head','content')){
   $endpoint=if($kind -eq 'head'){'read/latest/version'}else{'read/blob/content/latest/version'}
   Check ((ReadPath $endpoint $path "$item.$kind.after") -eq 200) "$item $kind read after failure"
   Check ((Get-FileHash "$item.$kind.before").Hash -eq (Get-FileHash "$item.$kind.after").Hash) "$item $kind unchanged (byte comparison)"
  }
  Check ((ReadPath 'read/all/versions' $path "$item.history") -eq 200) "$item history read"; Show "$item.history"
 }
 # Query the same activity by workflow, correlation and transaction.
 $wf = @(Audit "audit/workflow/$workflow" 'audit-workflow.json' '6. Entire workflow audit trail')
 $co = @(Audit "audit/corr/$run" 'audit-correlation.json' '7. Correlation audit trail')
 # Use the actual transaction ID returned by the server for the successful batch.
 $actualTxn = $b.after[0].transactionId
 $auditP=(Get-Content inventory.head.before -Raw | ConvertFrom-Json).path
 $auditQ=(Get-Content order.head.before -Raw | ConvertFrom-Json).path
 $auditShared=(Get-Content init.out -Raw | ConvertFrom-Json).path
 Check (![string]::IsNullOrWhiteSpace($actualTxn)) 'server returned transaction ID'
 $tx = @(Audit "audit/txn/$actualTxn" 'audit-commit.json' '8. Successful transaction audit')
 $combined = @(Audit "audit/workflow/$workflow/corr/$run/txn/$actualTxn" 'audit-combined.json' '9. Workflow + correlation + transaction audit')
 $failed = @(Audit "audit/txn/$rollbackTxn" 'audit-rollback.json' '10. Attempted rollback transaction audit')

 Section '11. Verification summary'
 foreach ($group in @("wf", "co", "tx", "combined")) {
     $records = @(Get-Variable -Name $group -ValueOnly)
     Check (@($records | Where-Object { $_.workflowId -ne $workflow -or $_.correlationId -ne $run }).Count -eq 0) 'consistent workflow and correlation metadata'
 }
 foreach ($group in @("wf", "co", "tx", "combined")) {
     $records = @(Get-Variable -Name $group -ValueOnly)
     foreach ($path in @($auditP,$auditQ)) {
         Check (@($records | Where-Object { $_.path -eq $path -and $_.transactionId -eq $actualTxn -and $_.transactionResult -eq 'COMMITTED' }).Count -ge 1) "committed audit record: $path"
     }
 }
 foreach ($group in @("wf", "co")) {
     $records = @(Get-Variable -Name $group -ValueOnly)
     Check (@($records | Where-Object { $_.path -eq $auditShared -and $_.principal -eq 'initializer' }).Count -ge 1) 'initializer present in audit'
     if ($as -eq 200) { Check (@($records | Where-Object { $_.path -eq $auditShared -and $_.principal -eq 'agent-A' }).Count -ge 1) 'agent A present in audit' }
     if ($bs -eq 200) { Check (@($records | Where-Object { $_.path -eq $auditShared -and $_.principal -eq 'agent-B' }).Count -ge 1) 'agent B present in audit' }
 }
 Write-Host 'PASS: committed state and cross-path audit verified.'
 Write-Host 'Concurrent requests do not prove overlapping locks or intermediate invisibility.'
 $h = @(Get-Content inventory.history -Raw | ConvertFrom-Json)
 $evidence = @($h + $wf + $co + $failed | Where-Object { $_.transactionResult -eq 'ROLLED_BACK' -and $_.transactionId -eq $rollbackTxn -and $_.path -eq $auditP })
 if ($evidence.Count -eq 0) {
     Write-Host 'INCONCLUSIVE: no matching rollback history; HEAD and content preservation passed.'
     exit 2
 }
 Write-Host 'PASS: rollback history recorded and both HEADs unchanged.'
 exit 0
} catch {
    Write-Host $_ -ForegroundColor Red
    exit 1
} finally {
    Write-Host "`nResponse files retained: $tmp"
    Write-Host "Store path retained: $root"
    Write-Host "Workflow ID: $workflow"
    Write-Host "Correlation ID: $run"
    Write-Host "Attempted rollback transaction ID: $rollbackTxn"
}
