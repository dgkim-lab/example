# GPG처럼 X.509 인증서로 파일 주고받기

GPG에서 수신자의 공개키로 파일을 암호화하듯, CMS에서는 수신자의 X.509 인증서에 담긴 공개키를 사용한다. 수신자는 자신의 개인 키로 파일을 복호화한다. Windows에서는 GPG를 별도로 설치하지 않아도 PowerShell과 인증서 저장소로 이 작업을 할 수 있다.

## GPG와 CMS 비교

| 작업 | GPG (OpenPGP) | X.509와 CMS |
|---|---|---|
| 키 생성 | `gpg --generate-key` | `openssl req -x509 -newkey rsa:3072` |
| 공개키 배포 | 공개키를 내보낸 `.asc` 파일 | 공개 인증서 `cert.pem` 또는 `.cer` 파일 |
| 개인 키 보관 | GnuPG가 관리 | PEM 파일 또는 Windows 키 저장소 |
| 암호화 | `gpg --encrypt` | `openssl cms -encrypt` |
| 복호화 | `gpg --decrypt` | `openssl cms -decrypt` |
| 전자서명 | `gpg --sign` | `openssl cms -sign` |
| 서명 검증 | `gpg --verify` | `openssl cms -verify` |
| 다중 수신자 | 수신자마다 `--recipient` 지정 | 수신자 인증서를 차례로 지정 |
| 신뢰 확인 | 공개키 지문 대조, Web of Trust 등 | 인증서 지문 대조, 인증 기관(CA)의 인증 경로 검증 등 |

GnuPG에는 X.509 인증서와 CMS를 다루는 [gpgsm](https://www.gnupg.org/documentation/manuals/gnupg/Invoking-GPGSM.html)도 있다. 일반 `gpg` 명령이 사용하는 OpenPGP와 CMS는 키와 암호문 형식이 달라 그대로 교환할 수 없다.

## Bob이 Alice에게 파일 보내기

아래 명령은 각자 자신의 컴퓨터에서 [예제 디렉터리](README.md)를 열고 실행한다. 이미 인증서가 있다면 생성 단계는 건너뛴다.

### 1. Alice가 공개 인증서를 보낸다

```sh
./create.sh Alice
cp keys/Alice/cert.pem alice.pem
openssl x509 -in alice.pem -noout -fingerprint -sha256
```

Alice는 Bob에게 **alice.pem만** 보낸다. 개인 키인 `keys/Alice/key.pem`은 Alice가 보관한다. 반대로 Alice도 Bob에게 파일을 보내려면 Bob이 같은 방법으로 자신의 공개 인증서를 공유한다.

### 2. Bob이 지문을 확인하고 암호화한다

```sh
openssl x509 -in alice.pem -noout -fingerprint -sha256
```

자체 서명 인증서는 CA 없이 사용할 수 있다. 처음 교환할 때는 Bob이 출력한 지문 전체를 Alice가 전화 등 별도의 신뢰할 수 있는 경로로 알려 준 값과 대조한다. CN은 누구나 같은 이름으로 지정할 수 있다.

지문이 일치하면 Bob은 다음 명령으로 파일을 암호화하고 `secret.cms`를 Alice에게 보낸다.

```sh
openssl cms -encrypt -aes256 -binary -outform PEM \
    -in secret.zip -out secret.cms alice.pem
```

### 3. Alice가 복호화한다

```sh
./decrypt.sh Alice < secret.cms > restored.zip
```

같은 작업을 OpenSSL 명령으로 직접 실행할 수도 있다.

```sh
openssl cms -decrypt -inform PEM \
    -in secret.cms -out restored.zip \
    -recip keys/Alice/cert.pem -inkey keys/Alice/key.pem
```

이 예제는 ZIP 파일의 원본 바이트를 암호화한다. Windows 수신자가 이 저장소의 `decrypt.ps1 -OutFile`을 사용한다면 [PowerShell 파일 호환 예제](README.md)처럼 먼저 Base64로 변환해야 한다.

## 여러 사람이 같은 파일을 열어야 할 때

Bob이 Alice와 Charlie에게 파일을 보내고 자신도 나중에 열어 보려면 세 사람의 공개 인증서를 모두 지정한다.

```sh
openssl cms -encrypt -aes256 -binary -outform PEM \
    -in secret.zip -out group.cms alice.pem bob.pem charlie.pem
```

세 사람은 각자 자신의 개인 키만으로 `group.cms`를 복호화할 수 있다. Bob이 자신의 인증서를 생략하면 발신자라는 이유만으로는 나중에 복호화할 수 없다.

## 발신자 확인과 전자서명

Alice의 공개 인증서를 가진 사람은 누구나 Alice에게 보낼 암호문을 만들 수 있다. Alice가 Bob이 보낸 파일인지 확인하려면 Bob이 서명하고 Alice가 신뢰할 수 있는 Bob의 서명용 인증서로 검증해야 한다. 이 예제의 Windows 인증서는 문서 암호화용이므로 서명용 인증서를 별도로 준비하는 편이 좋다.

## 스크립트 확장 아이디어

현재 구현한 기능은 인증서 생성(`create`), 암호화(`encrypt`), 복호화(`decrypt`)다. 다음은 셸과 PowerShell 양쪽에 추가할 수 있는 기능이다.

| 제안 명령 | 용도 |
|---|---|
| `list` | 보관 중인 인증서 목록 조회 |
| `export` / `import` | 공개 인증서 내보내기와 가져오기 |
| `fingerprint` | 인증서의 SHA-256 지문 확인 |
| `sign` / `verify` | 전자서명 생성과 검증 |

명령별 옵션은 [OpenSSL CMS 문서](https://docs.openssl.org/master/man1/openssl-cms/)에서 확인할 수 있다.
