$scriptPath = Join-Path $PSScriptRoot '..\scripts\install-vcperf.ps1'

Describe 'vcperf startup feed cache' {
	BeforeEach {
		$env:LOCALAPPDATA = Join-Path $TestDrive 'LocalAppData'
		. $scriptPath -SkipMain
		New-Item -Path $installDir -ItemType Directory -Force | Out-Null
	}

	It 'treats a recent feed refresh as fresh' {
		[IO.File]::WriteAllText($feedCacheFile,
			([DateTime]::UtcNow.AddMinutes(-30).ToString('o', [Globalization.CultureInfo]::InvariantCulture)),
			[Text.Encoding]::ASCII)

		Test-FeedCacheFresh | Should Be $true
	}

	It 'treats an old feed refresh as stale' {
		[IO.File]::WriteAllText($feedCacheFile,
			([DateTime]::UtcNow.AddHours(-25).ToString('o', [Globalization.CultureInfo]::InvariantCulture)),
			[Text.Encoding]::ASCII)

		Test-FeedCacheFresh | Should Be $false
	}

	It 'treats an invalid cache marker as stale' {
		[IO.File]::WriteAllText($feedCacheFile, 'not-a-timestamp', [Text.Encoding]::ASCII)

		Test-FeedCacheFresh | Should Be $false
	}

	It 'treats a future cache timestamp as stale' {
		[IO.File]::WriteAllText($feedCacheFile,
			([DateTime]::UtcNow.AddHours(1).ToString('o', [Globalization.CultureInfo]::InvariantCulture)),
			[Text.Encoding]::ASCII)

		Test-FeedCacheFresh | Should Be $false
	}

	It 'finds only package directories containing vcperf.exe' {
		$valid = Join-Path $installDir 'Microsoft.Cpp.vcperf.2.9.26072903'
		$invalid = Join-Path $installDir 'Microsoft.Cpp.vcperf.2.8.1'
		New-Item -Path (Join-Path $valid 'tools\x64') -ItemType Directory -Force | Out-Null
		New-Item -Path (Join-Path $valid 'tools\x64\vcperf.exe') -ItemType File -Force | Out-Null
		New-Item -Path $invalid -ItemType Directory -Force | Out-Null

		(Get-VcperfDir).Name | Should Be 'Microsoft.Cpp.vcperf.2.9.26072903'
	}

	It 'compares version parts numerically' {
		Compare-VersionParts @(2, 9, 26072903) @(2, 9, 26072902) | Should Be 1
		Compare-VersionParts @(2, 9) @(2, 9, 0) | Should Be 0
	}
}
