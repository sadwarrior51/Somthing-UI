# Reads left / right battery from CMF / Nothing buds. Prints e.g.  L=80 R=75
# Protocol from github.com/DaniChimi/taskbar-battery (MIT, (c) 2026 Daniele Chiminelli)
$ErrorActionPreference = 'Stop'
$svc = 'aeac4a03-dff5-498f-843a-34487cf133eb'

function Parse-Battery([byte[]]$b) {
    for ($s = 0; $s + 8 -lt $b.Length; $s++) {
        if ($b[$s] -ne 0x55) { continue }
        $cmd = ([int]$b[$s+3] -bor ([int]$b[$s+4] -shl 8)) -bor 0x8000
        $len = [int]$b[$s+5] -bor ([int]$b[$s+6] -shl 8)
        if ($cmd -ne 0xC007 -or $len -lt 1 -or $s + 8 + $len -gt $b.Length) { continue }
        $r = @{ L = '--'; R = '--' }
        for ($i = 0; $i -lt $b[$s+8] -and 2 * $i + 2 -lt $len; $i++) {
            $at = $s + 9 + 2 * $i
            $pct = [int]$b[$at+1] -band 0x7F
            if ($b[$at] -eq 2) { $r.L = $pct }
            if ($b[$at] -eq 3) { $r.R = $pct }
        }
        return "L=$($r.L) R=$($r.R)"
    }
}

function Get-Battery {
    Add-Type @"
using System; using System.Net; using System.Net.Sockets;
public class BthEndPoint : EndPoint {
    ulong addr; Guid service;
    public BthEndPoint(ulong a, Guid s) { addr = a; service = s; }
    public override AddressFamily AddressFamily { get { return (AddressFamily)32; } }
    public override SocketAddress Serialize() {
        var sa = new SocketAddress((AddressFamily)32, 30);
        byte[] a = BitConverter.GetBytes(addr), g = service.ToByteArray();
        for (int i = 0; i < 8; i++) sa[2 + i] = a[i];
        for (int i = 0; i < 16; i++) sa[10 + i] = g[i];
        return sa;
    }
}
"@
    $nodes = Get-PnpDevice -PresentOnly | Where-Object { $_.InstanceId -like "BTHENUM\{$svc}*" }
    foreach ($n in $nodes) {
        if ($n.InstanceId -notmatch '&([0-9A-Fa-f]{12})_[^&\\]*$') { continue }
        $address = [Convert]::ToUInt64($Matches[1], 16)
        $sock = New-Object System.Net.Sockets.Socket ([System.Net.Sockets.AddressFamily]32), ([System.Net.Sockets.SocketType]::Stream), ([System.Net.Sockets.ProtocolType]3)
        try {
            $sock.ReceiveTimeout = 4000
            $sock.Connect((New-Object BthEndPoint $address, ([guid]$svc)))
            [void]$sock.Send([byte[]](0x55,0x60,0x01,0x07,0xC0,0x00,0x00,0x01,0xAC,0xDF))
            $all = New-Object System.Collections.Generic.List[byte]
            $buf = New-Object byte[] 256
            for ($t = 0; $t -lt 6; $t++) {
                $count = $sock.Receive($buf)
                if ($count -le 0) { break }
                for ($i = 0; $i -lt $count; $i++) { $all.Add($buf[$i]) }
                $result = Parse-Battery $all.ToArray()
                if ($result) { return $result }
            }
        } catch {
            [Console]::Error.WriteLine($_.Exception.Message)
        } finally { $sock.Close() }
    }
}

$out = Get-Battery
if ($out) { $out } else { 'L=-- R=--' }
