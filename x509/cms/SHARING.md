# CMS 공개 인증서 공유하기

Alice가 암호화된 메시지를 받고 싶다면 먼저 Bob에게 자신의 공개 인증서를 보낸다. Bob은 이 인증서로 메시지를 암호화하고, Alice는 자신이 보관한 개인 키로 복호화한다.

**공유할 파일은 공개 인증서 한 개뿐이다.** `key.pem`, 개인 키가 포함된 `.pfx`나 `.p12`, 키 디렉터리 전체는 보내지 않는다.

## 1. Alice가 인증서를 내보낸다

[인증서 생성 방법](README.md)에 따라 인증서를 한 번 만든 뒤, 생성한 환경에 맞는 명령을 실행한다. 아래 예제에서는 PEM 형식에 `.pem`, 바이너리 DER 형식에 `.cer` 확장자를 쓴다.

### OpenSSL

Bob이 OpenSSL을 사용하면 기존 공개 인증서를 복사해서 보낸다.

```sh
cp keys/Alice/cert.pem Alice.pem
```

Bob이 Windows를 사용하면 같은 인증서를 DER 형식으로 내보낸다.

```sh
openssl x509 -in keys/Alice/cert.pem -outform DER -out Alice.cer
```

### Windows PowerShell

현재 사용자의 개인 인증서 저장소에서 인증서를 찾아 내보낸다. 개인 키는 Windows에 남는다.

```powershell
$cert = @(Get-ChildItem Cert:\CurrentUser\My -DocumentEncryptionCert |
    Where-Object Subject -eq 'CN=Alice')
if ($cert.Count -ne 1) { throw 'Expected one certificate for Alice' }
Export-Certificate -Cert $cert[0] -FilePath Alice.cer -Type CERT
```

## 2. Alice와 Bob이 SHA-256 지문을 대조한다

이메일, 메신저, 웹사이트, GitHub 또는 사내 공유 폴더로 인증서를 전달할 수 있다. 공개 배포 시 인증서에 표시되는 이름과 이메일 주소 등도 공개된다.

Alice는 원본에서, Bob은 받은 파일에서 아래 명령 중 하나로 지문을 구한다. 처음 받거나 인증서가 바뀌었을 때는 전화 등 별도의 신뢰할 수 있는 경로로 지문 전체를 대조한다. 일치하지 않으면 해당 인증서로 암호화하지 않는다.

```sh
# OpenSSL에서 PEM 파일 확인
openssl x509 -in Alice.pem -noout -fingerprint -sha256

# OpenSSL에서 DER 파일 확인
openssl x509 -inform DER -in Alice.cer -noout -fingerprint -sha256
```

```powershell
# Windows에서 위 절차로 내보낸 DER 파일 확인
(Get-FileHash .\Alice.cer -Algorithm SHA256).Hash
```

OpenSSL 출력에서 콜론을 빼고 비교한다. PowerShell의 파일 해시가 인증서 지문과 일치하는 것은 파일이 DER 형식이기 때문이다. PEM 텍스트를 그대로 해시하면 다른 값이 나온다.

## 3. Bob이 인증서를 사용한다

### OpenSSL

Bob의 컴퓨터에서 새 디렉터리를 만든다. 이미 존재하면 작업을 멈추고 기존 인증서를 확인한다. 특히 자신의 키가 있는 디렉터리에 덮어쓰지 않는다.

```sh
mkdir -p keys
mkdir keys/Alice
```

받은 형식에 따라 아래 두 명령 중 하나만 실행한다.

```sh
# PEM을 받은 경우
cp Alice.pem keys/Alice/cert.pem

# DER을 받은 경우
openssl x509 -inform DER -in Alice.cer -out keys/Alice/cert.pem
```

이제 Bob은 Alice의 개인 키 없이도 기존 스크립트로 메시지를 암호화할 수 있다.

```sh
echo 'Hello Alice' | ./encrypt.sh Alice > message.cms
```

### Windows PowerShell

문서 암호화 용도가 설정된 인증서라면 파일을 직접 지정할 수 있다.

```powershell
Protect-CmsMessage -To .\Alice.cer -Content 'Hello Alice' |
    Set-Content message.cms -Encoding ascii
```

`create.sh`로 새로 발급하는 인증서에는 Windows 문서 암호화용 확장 키 사용(EKU, `1.3.6.1.4.1.311.80.1`)이 포함된다. 이 용도가 없는 기존 인증서는 DER로 변환해도 용도가 추가되지 않는다. 기존 인증서로 암호화하려면 Windows에서 OpenSSL 3를 사용할 수 있다.

```powershell
'Hello Alice' | openssl cms -encrypt -aes256 -binary -outform PEM -out message.cms Alice.cer
```

상대방 인증서를 보관하려면 현재 사용자의 다른 사람 저장소에 가져올 수 있다.

```powershell
Import-Certificate -FilePath .\Alice.cer -CertStoreLocation Cert:\CurrentUser\AddressBook
```

현재 `encrypt.ps1`은 `CurrentUser\My`만 검색한다. `AddressBook`에 가져온 인증서는 위의 파일 지정 방식으로 사용한다.

## 4. Alice가 복호화한다

Bob은 `message.cms`를 Alice에게 보낸다. Alice는 개인 키가 있는 환경에서 다음 중 하나를 실행한다.

```sh
./decrypt.sh Alice < message.cms
```

```powershell
.\decrypt.ps1 -Path message.cms
```

파일 자체를 주고받을 때는 [README의 파일 암호화 예제](README.md)를 참고한다. PowerShell의 파일 모드는 원본 바이트를 Base64로 변환해서 암호화한다.

## 확장 제안

현재 예제에는 아래 관리 명령이 구현되어 있지 않다. [GPG 방식으로 확장](GPG.md)한다면 다음과 같이 사용할 수 있다.

| 작업 | 셸 | PowerShell |
|---|---|---|
| 공개 인증서 내보내기 | `./export.sh Alice > Alice.pem` | `.\export.ps1 -CN Alice` |
| 상대방 인증서 가져오기 | `./import.sh Bob.pem` | `.\import.ps1 -Path Bob.cer` |
| 목록 조회 | `./list.sh` | `.\list.ps1` |
| 지문 확인 | `./fingerprint.sh Bob` | `.\fingerprint.ps1 -CN Bob` |

Windows의 `My`와 `AddressBook`처럼 셸에서도 자신의 키와 상대방의 공개 인증서를 분리하는 구조를 고려할 수 있다. 아래는 제안 구조이며 현재 스크립트는 `keys/<CN>/`을 사용한다.

```text
keys/
├── private/
│   └── Alice/
│       ├── cert.pem
│       └── key.pem
└── public/
    ├── Bob.pem
    └── Charlie.pem
```
