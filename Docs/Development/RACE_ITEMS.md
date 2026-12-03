# 기능성 레이스 아이템

아이템 뽑기는 플레이로 번 일반 코인을 사용한다. 1회는 500코인, 10회는 4,500코인이며 가격과 등급 가중치는 `Source/ItemConfig.luau`의 Draw에서 관리한다. 기본 아이템은 로켓 부스터·물풍선·바나나·보호막이다. 해금한 아이템은 계속 소유하며 로비에서 최대 4개를 장착한다.

미보유 후보가 있는 등급만 남겨 가중치를 정규화한 뒤, 그 등급에서 개별 가중치에 따라 아이템을 뽑는다. 화면의 확률과 서버 추첨이 같은 계산을 사용한다. 10회 뽑기는 매 회 후보를 갱신한다. 과거 잔액의 출처를 확인할 수 없는 프로필은 기존 코인 총액을 보존하고, 이후 정산한 플레이 보상부터 뽑기 가능 잔액으로 기록한다.

레이스 박스는 코인을 소모하지 않는다. 출발 시 각 선수의 장착 목록을 복사하고 순위와 모드에 맞춰 그 안에서 추첨한다. 듀오는 박스마다 추첨 기준 선수를 교대하며 사용 슬롯 하나를 공유한다. 장착 후보가 없는 선수는 건너뛴다.

## 아트 연결과 검증 범위

승인된 로우폴리 3D풍 원본은 `Assets/RaceItems/IconsLowPolyOriginal.png`이며, 게임용 `ItemIcons.png`는 1024×1024 RGBA, 4열×4행으로 구성된다. 경험의 Asset Manager에 ItemIcons 이름으로 등록하거나 IconAtlas.Image에 등록된 이미지 ID를 지정한다. 슬롯·인벤토리·결과창은 동일한 매핑을 사용한다. RaceChestClosed.png와 RaceChestOpen.png는 Asset Manager에 각각 같은 이름으로 등록한다.

실제 Roblox DataStore 재접속, 네트워크 동시 사용, 모바일 터치와 PC 레이아웃, 설치형 아이템 모델과 맵별 접촉은 대상 Place 복제본에서 확인해야 한다. 자석은 기존 박스를 끌어오며, 트랙 코인 오브젝트의 지급 경로는 현재 소스에 없다.

## Studio 복제본에 적용

`rojo build RaceItemsReview.project.json -o RaceItemsReview.rbxmx`로 검토용 모델을 만든다. 별도 Place 복제본의 ServerStorage에 삽입한 뒤 현재 Place의 코드와 비교해 반영한다. PaddleServer와 PaddleClient는 기존 Script와 LocalScript를 유지하고 Source만 반영한다. 일일·캐시 상점에 미커밋 수정이 있다면 기존 변경과 비교한 뒤 기능성 아이템 부분만 통합한다. 이 manifest는 전체 Place 동기화용이 아니다.
