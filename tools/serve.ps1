$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..')).TrimEnd([IO.Path]::DirectorySeparatorChar)
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 8000)
$contentTypes = @{
  ".html" = "text/html; charset=utf-8"
  ".css" = "text/css; charset=utf-8"
  ".js" = "text/javascript; charset=utf-8"
  ".svg" = "image/svg+xml"
  ".png" = "image/png"
  ".jpg" = "image/jpeg"
  ".jpeg" = "image/jpeg"
  ".ico" = "image/x-icon"
}

$listener.Start()
Write-Output "Serving http://127.0.0.1:8000/"

while ($listener.Server.IsBound) {
  $client = $listener.AcceptTcpClient()

  try {
    $stream = $client.GetStream()
    $reader = [IO.StreamReader]::new($stream, [Text.Encoding]::ASCII, $false, 1024, $true)
    $requestLine = $reader.ReadLine()

    if ([string]::IsNullOrWhiteSpace($requestLine)) {
      continue
    }

    while ($null -ne ($header = $reader.ReadLine()) -and $header.Length -gt 0) {}

    $parts = $requestLine.Split(" ")
    $relativePath = [Uri]::UnescapeDataString(($parts[1] -split "\?", 2)[0].TrimStart("/"))
    if ([string]::IsNullOrWhiteSpace($relativePath)) {
      $relativePath = "index.html"
    }

    $filePath = [IO.Path]::GetFullPath([IO.Path]::Combine($root, $relativePath))
    $isInWorkspace = $filePath.StartsWith(
      $root + [IO.Path]::DirectorySeparatorChar,
      [StringComparison]::OrdinalIgnoreCase
    )

    if (!$isInWorkspace -or !(Test-Path -LiteralPath $filePath -PathType Leaf)) {
      $status = "404 Not Found"
      $body = [Text.Encoding]::UTF8.GetBytes("Not found")
      $contentType = "text/plain; charset=utf-8"
    } else {
      $status = "200 OK"
      $body = [IO.File]::ReadAllBytes($filePath)
      $extension = [IO.Path]::GetExtension($filePath).ToLowerInvariant()
      $contentType = $contentTypes[$extension]
      if ([string]::IsNullOrWhiteSpace($contentType)) {
        $contentType = "application/octet-stream"
      }
    }

    $responseHeaders = "HTTP/1.1 $status`r`nContent-Type: $contentType`r`nContent-Length: $($body.Length)`r`nConnection: close`r`n`r`n"
    $headerBytes = [Text.Encoding]::ASCII.GetBytes($responseHeaders)
    $stream.Write($headerBytes, 0, $headerBytes.Length)
    if ($body.Length -gt 0) {
      $stream.Write($body, 0, $body.Length)
    }
    $stream.Flush()
  } catch {
    Write-Warning "Falha ao atender requisição: $_"
  } finally {
    $client.Close()
  }
}
