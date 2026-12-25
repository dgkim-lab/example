# CMS 메시지와 파일 암호화

- [공개 인증서 내보내기, 지문 확인 및 가져오기](SHARING.md)
- [GPG와 CMS 비교 및 다중 수신자 암호화](GPG.md)

이 디렉터리에서 실행한다. `Alice`는 원하는 CN(영문, 숫자, 점, 밑줄, 하이픈)으로 바꾼다.
인증서는 한 번만 생성한다. 같은 이름으로 다시 생성하면 기존 키를 보호하기 위해 중단한다.
아래 예제의 출력 파일은 덮어쓰므로 새 파일명을 사용한다.

## OpenSSL 3

```sh
./create.sh Alice
echo '안녕하세요!' | ./encrypt.sh Alice > message.cms
./decrypt.sh Alice < message.cms

./encrypt.sh Alice < input.zip > file.cms
./decrypt.sh Alice < file.cms > restored.zip
cmp input.zip restored.zip
```

표준 입력과 출력을 사용하므로 텍스트와 바이너리 파일을 같은 방식으로 처리한다.
현재 작업 폴더의 `keys/Alice/cert.pem`은 공개 인증서이고 `key.pem`은 암호 없는 실습용 개인 키다.
공개 인증서만 공유한다. Git은 keys 폴더와 PEM, CER, CMS 파일을 무시한다.

### pass에 저장한 인증서와 개인 키로 암호화 및 복호화

Bash와 `/dev/fd`를 지원하는 환경에서 다음과 같이 실행한다.

```sh
./encrypt.sh --pass Alice < input.zip > message.cms
./decrypt.sh --pass Alice < message.cms > restored.zip
```

Sectigo에서 발급받은 S/MIME 인증서처럼 이메일 주소로 관리할 때는 해당 주소를 사용한다.

```sh
./encrypt.sh --pass alice@example.com < input.zip > message.cms
./decrypt.sh --pass alice@example.com < message.cms > restored.zip
```

| `--pass`에 전달하는 값 | pass 경로 |
| --- | --- |
| `Alice` 또는 `cn=Alice` | `x509/cn=Alice/` |
| `alice@example.com` 또는 `email=alice@example.com` | `x509/email=alice@example.com/` |

입력한 식별자의 대소문자를 그대로 사용해 pass 경로를 선택한다.

발급기관별로 정리한 항목은 `--pass-entry`에 저장소 루트 기준 디렉터리 경로를 전달한다.
예를 들어 `x509/sectigo/alice@example.com/`에 PEM 항목을 저장했다면 다음과 같이 실행한다.

```sh
./encrypt.sh --pass-entry 'x509/sectigo/alice@example.com' < input.zip > message.cms
./decrypt.sh --pass-entry 'x509/sectigo/alice@example.com' < message.cms > restored.zip
```

암호화는 해당 경로의 `cert.pem`을 읽고, 복호화는 `key.pem`도 읽는다.
두 항목 모두 PEM 형식으로 저장한다. YubiKey로 pass를 보호하면 인증서를 읽을 때도 PIN을 요청할 수 있다.
개인 키는 파이프로 OpenSSL에 전달한다.
항목을 읽지 못하면 중단한다. 옵션을 생략하면 기존처럼 로컬 파일을 사용한다.

## Windows PowerShell 5.1

```powershell
.\create.ps1 -CN Alice
.\encrypt.ps1 -CN Alice -Message '안녕하세요!' | Set-Content message.cms -Encoding ascii
.\decrypt.ps1 -Path message.cms

.\encrypt.ps1 -CN Alice -Path input.txt | Set-Content file.cms -Encoding ascii
.\decrypt.ps1 -Path file.cms -OutFile restored.txt
(Get-FileHash input.txt).Hash -eq (Get-FileHash restored.txt).Hash
```

복호화할 때는 Windows가 암호문에 맞는 개인 키를 찾는다.
`-Encoding ascii`는 CMS 암호문을 저장할 때만 적용한다.
파일은 원본 바이트를 Base64 문자열로 변환한 뒤 암호화한다.
복호화 시 `-OutFile`을 지정하면 원래 인코딩과 줄바꿈까지 복원한다.
ZIP이나 이미지도 가능하다. 파일 전체와 변환된 문자열을 메모리에 올리므로 작은 파일 실습에 적합하다.

인증서는 `Cert:\CurrentUser\My`에 남는다. `certmgr.msc`에서 개인 → 인증서로 확인하거나 다음 명령을 쓴다.

```powershell
Get-ChildItem Cert:\CurrentUser\My -DocumentEncryptionCert
```

### S/MIME 인증서를 사용하는 경우

기존 스크립트는 PowerShell의 `Protect-CmsMessage`로 문서 암호화 인증서를 사용한다. S/MIME 인증서는 PowerShell에서 .NET의 `EnvelopedCms`를 호출해 사용할 수 있다. 두 방식 모두 표준 CMS를 생성한다. [PowerShell CMS 문서](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/protect-cmsmessage?view=powershell-5.1)

`encrypt-envelopedcms.ps1`은 `Cert:\CurrentUser\My`에서 이메일이 일치하는 인증서 하나를 선택한다. `decrypt-envelopedcms.ps1`은 암호문에 해당하는 개인 키를 사용한다.

```powershell
.\encrypt-envelopedcms.ps1 -EmailAddress alice@example.com -Message '안녕하세요!' |
    Set-Content message.cms -Encoding ascii
.\decrypt-envelopedcms.ps1 -Path message.cms

.\encrypt-envelopedcms.ps1 -EmailAddress alice@example.com -Path input.zip |
    Set-Content file.cms -Encoding ascii
.\decrypt-envelopedcms.ps1 -Path file.cms -OutFile restored.zip
(Get-FileHash input.zip).Hash -eq (Get-FileHash restored.zip).Hash
```

파일은 원본 바이트를 암호화하므로 복호화할 때 `-OutFile`을 지정한다. OpenSSL의 `cms -decrypt -inform PEM`으로도 복원할 수 있다. 기존 `decrypt.ps1 -OutFile`은 복호화한 내용이 Base64 문자열인 경우에 사용한다.

## OpenSSL 3에서 Windows 수신자에게 보내기

Windows에서 공개 인증서만 내보내고 Alice.cer를 OpenSSL 쪽에 복사한다.

```powershell
$cert = Get-ChildItem Cert:\CurrentUser\My -DocumentEncryptionCert | Where-Object Subject -eq 'CN=Alice'
Export-Certificate -Cert $cert -FilePath Alice.cer
```

PowerShell 파일 예제와 호환되도록 OpenSSL에서도 파일을 먼저 Base64로 변환한다.

```sh
openssl base64 -in input.txt | openssl cms -encrypt -binary -aes256 -outform PEM Alice.cer > file.cms
```

Windows에서 위의 `decrypt.ps1 -Path file.cms -OutFile restored.txt`로 복원한다.
