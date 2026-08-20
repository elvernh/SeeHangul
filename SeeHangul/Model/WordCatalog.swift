//
//  WordCatalog.swift
//  SeeHangul
//
//  Raw classifier labels are never surfaced. Everything the camera recognises is
//  mapped through this curated table first, so the learner only ever sees
//  TOPIK-appropriate vocabulary.
//

import Foundation

struct CatalogEntry {
    var word: Word
    /// Classifier labels that should resolve to this word. Lowercase, and either
    /// a full identifier ("coffee_cup") or a single token ("cup").
    var aliases: [String]
}

enum WordCatalog {
    /// Looks a classifier identifier up, most specific match first.
    static func word(forLabel label: String) -> Word? {
        let identifier = label.lowercased()
        let tokens = Set(identifier.split(whereSeparator: { !$0.isLetter }).map(String.init))

        // 1. The whole identifier is a known alias.
        if let hit = entries.first(where: { $0.aliases.contains(identifier) }) {
            return hit.word
        }
        // 2. One of the identifier's tokens is a known alias.
        if let hit = entries.first(where: { entry in
            entry.aliases.contains { tokens.contains($0) }
        }) {
            return hit.word
        }
        // 3. An alias appears inside the identifier ("hot_dog_bun" → bread).
        if let hit = entries.first(where: { entry in
            entry.aliases.contains { identifier.contains($0) }
        }) {
            return hit.word
        }
        return nil
    }

    static func word(forHangul hangul: String) -> Word? {
        entries.first { $0.word.hangul == hangul }?.word
    }

    static var allWords: [Word] { entries.map(\.word) }

    /// Stands in for a capture when the camera itself is unavailable, so the
    /// scan flow stays walkable in the simulator and in previews.
    static var demoWords: [Word] {
        ["의자", "컵", "책", "창문", "커피", "가방"].compactMap(word(forHangul:))
    }

    // MARK: - The table

    static let entries: [CatalogEntry] = [
        make("컵", "keop", "Cup", .kitchen, 1,
             "컵이 책상 위에 있어요.", "The cup is on the desk.",
             ["cup", "mug", "coffee_cup", "teacup", "tumbler"]),
        make("그릇", "geu-reut", "Bowl", .kitchen, 1,
             "그릇에 밥이 있어요.", "There is rice in the bowl.",
             ["bowl", "mixing_bowl"]),
        make("접시", "jeop-si", "Plate", .kitchen, 1,
             "접시를 씻어요.", "I wash the plate.",
             ["plate", "dish", "saucer"]),
        make("숟가락", "sut-ga-rak", "Spoon", .kitchen, 1,
             "숟가락으로 국을 먹어요.", "I eat soup with a spoon.",
             ["spoon", "wooden_spoon", "ladle"]),
        make("젓가락", "jeot-ga-rak", "Chopsticks", .kitchen, 1,
             "젓가락을 잘 써요.", "I use chopsticks well.",
             ["chopsticks", "chopstick"]),
        make("포크", "po-keu", "Fork", .kitchen, 1,
             "포크가 없어요.", "There is no fork.",
             ["fork"]),
        make("칼", "kal", "Knife", .kitchen, 1,
             "칼이 아주 날카로워요.", "The knife is very sharp.",
             ["knife", "kitchen_knife", "cleaver"]),
        make("냉장고", "naeng-jang-go", "Refrigerator", .kitchen, 1,
             "냉장고에 우유가 있어요.", "There is milk in the refrigerator.",
             ["refrigerator", "fridge", "icebox"]),
        make("전자레인지", "jeon-ja-re-in-ji", "Microwave", .kitchen, 2,
             "전자레인지에 밥을 데워요.", "I warm the rice in the microwave.",
             ["microwave", "microwave_oven"]),
        make("주전자", "ju-jeon-ja", "Kettle", .kitchen, 2,
             "주전자에 물을 끓여요.", "I boil water in the kettle.",
             ["kettle", "teapot"]),
        make("냄비", "naem-bi", "Pot", .kitchen, 2,
             "냄비가 뜨거워요.", "The pot is hot.",
             ["saucepan", "cooking_pot", "pot", "pan"]),
        make("병", "byeong", "Bottle", .kitchen, 1,
             "병에 물이 가득해요.", "The bottle is full of water.",
             ["bottle", "water_bottle", "flask"]),
        make("물", "mul", "Water", .kitchen, 1,
             "물 한 잔 주세요.", "One glass of water, please.",
             ["water"]),
        make("커피", "keo-pi", "Coffee", .cafe, 1,
             "커피 한 잔 주세요.", "One coffee, please.",
             ["coffee", "espresso", "latte", "cappuccino"]),
        make("우유", "u-yu", "Milk", .kitchen, 1,
             "우유를 매일 마셔요.", "I drink milk every day.",
             ["milk"]),
        make("차", "cha", "Tea", .cafe, 1,
             "따뜻한 차를 마셔요.", "I drink warm tea.",
             ["tea"]),
        make("사과", "sa-gwa", "Apple", .kitchen, 1,
             "사과가 정말 달아요.", "The apple is really sweet.",
             ["apple"]),
        make("바나나", "ba-na-na", "Banana", .kitchen, 1,
             "바나나를 하나 먹어요.", "I eat one banana.",
             ["banana"]),
        make("오렌지", "o-ren-ji", "Orange", .kitchen, 1,
             "오렌지 주스를 좋아해요.", "I like orange juice.",
             ["orange", "tangerine", "citrus"]),
        make("빵", "ppang", "Bread", .kitchen, 1,
             "아침에 빵을 먹어요.", "I eat bread in the morning.",
             ["bread", "loaf", "baguette", "bagel", "toast"]),
        make("달걀", "dal-gyal", "Egg", .kitchen, 1,
             "달걀을 삶아요.", "I boil the egg.",
             ["egg"]),
        make("밥", "bap", "Rice", .kitchen, 1,
             "밥을 먹었어요?", "Have you eaten?",
             ["rice", "cooked_rice"]),
        make("피자", "pi-ja", "Pizza", .cafe, 1,
             "피자를 같이 먹어요.", "Let's eat pizza together.",
             ["pizza"]),
        make("케이크", "ke-i-keu", "Cake", .cafe, 1,
             "생일 케이크를 만들어요.", "I make a birthday cake.",
             ["cake", "cupcake"]),

        make("책", "chaek", "Book", .desk, 1,
             "이 책은 재미있어요.", "This book is interesting.",
             ["book", "textbook", "hardback", "paperback"]),
        make("책상", "chaek-sang", "Desk", .desk, 1,
             "책상 위가 깨끗해요.", "The top of the desk is clean.",
             ["desk", "writing_desk"]),
        make("의자", "ui-ja", "Chair", .desk, 1,
             "의자에 앉으세요.", "Please sit on the chair.",
             ["chair", "armchair", "stool", "seat"]),
        make("연필", "yeon-pil", "Pencil", .desk, 1,
             "연필로 이름을 써요.", "I write my name with a pencil.",
             ["pencil"]),
        make("펜", "pen", "Pen", .desk, 1,
             "펜을 빌려 주세요.", "Please lend me a pen.",
             ["pen", "ballpoint", "marker", "fountain_pen"]),
        make("공책", "gong-chaek", "Notebook", .desk, 1,
             "공책에 단어를 적어요.", "I write words in the notebook.",
             ["notepad", "exercise_book", "binder"]),
        make("노트북", "no-teu-buk", "Laptop", .desk, 1,
             "노트북이 아주 가벼워요.", "The laptop is very light.",
             ["notebook_computer", "laptop", "macbook"]),
        make("컴퓨터", "keom-pyu-teo", "Computer", .desk, 1,
             "컴퓨터를 켜세요.", "Please turn on the computer.",
             ["desktop_computer", "computer", "pc"]),
        make("모니터", "mo-ni-teo", "Monitor", .desk, 2,
             "모니터가 너무 밝아요.", "The monitor is too bright.",
             ["monitor", "screen", "display"]),
        make("키보드", "ki-bo-deu", "Keyboard", .desk, 2,
             "키보드 소리가 커요.", "The keyboard is loud.",
             ["computer_keyboard", "keyboard"]),
        make("마우스", "ma-u-seu", "Mouse", .desk, 2,
             "마우스가 안 움직여요.", "The mouse doesn't move.",
             ["computer_mouse", "mouse"]),
        make("가위", "ga-wi", "Scissors", .desk, 1,
             "가위로 종이를 잘라요.", "I cut the paper with scissors.",
             ["scissors", "shears"]),
        make("지우개", "ji-u-gae", "Eraser", .desk, 1,
             "지우개를 못 찾겠어요.", "I can't find the eraser.",
             ["eraser", "rubber"]),
        make("자", "ja", "Ruler", .desk, 1,
             "자로 선을 그어요.", "I draw a line with a ruler.",
             ["ruler", "tape_measure"]),
        make("종이", "jong-i", "Paper", .desk, 1,
             "종이 한 장 주세요.", "Please give me a sheet of paper.",
             ["paper", "sheet_of_paper"]),
        make("휴대폰", "hyu-dae-pon", "Mobile phone", .desk, 1,
             "휴대폰을 충전해요.", "I charge my phone.",
             ["mobile_phone", "cellphone", "smartphone", "phone", "iphone"]),
        make("이어폰", "i-eo-pon", "Earphones", .desk, 2,
             "이어폰으로 음악을 들어요.", "I listen to music with earphones.",
             ["earphone", "earphones", "earbuds", "headphones", "headphone"]),

        make("시계", "si-gye", "Clock", .home, 1,
             "시계가 열 시를 가리켜요.", "The clock points to ten.",
             ["clock", "wall_clock", "watch", "wristwatch"]),
        make("램프", "raem-peu", "Lamp", .home, 2,
             "램프를 켜 주세요.", "Please turn on the lamp.",
             ["table_lamp", "lamp", "lampshade"]),
        make("가방", "ga-bang", "Bag", .street, 1,
             "가방이 무거워요.", "The bag is heavy.",
             ["bag", "backpack", "handbag", "purse", "tote"]),
        make("지갑", "ji-gap", "Wallet", .street, 1,
             "지갑을 잃어버렸어요.", "I lost my wallet.",
             ["wallet", "billfold"]),
        make("열쇠", "yeol-soe", "Key", .home, 1,
             "열쇠가 여기 있어요.", "The key is here.",
             ["key", "keys", "keychain"]),
        make("안경", "an-gyeong", "Glasses", .home, 1,
             "안경을 써요.", "I wear glasses.",
             ["eyeglasses", "sunglasses", "spectacles", "glasses"]),
        make("문", "mun", "Door", .home, 1,
             "문을 닫아 주세요.", "Please close the door.",
             ["door", "doorway", "doorknob"]),
        make("창문", "chang-mun", "Window", .home, 1,
             "창문을 열어 주세요.", "Please open the window.",
             ["window", "windowpane"]),
        make("침대", "chim-dae", "Bed", .home, 1,
             "침대가 아주 편해요.", "The bed is very comfortable.",
             ["bed", "mattress"]),
        make("소파", "so-pa", "Sofa", .home, 1,
             "소파에서 쉬어요.", "I rest on the sofa.",
             ["sofa", "couch", "settee"]),
        make("텔레비전", "tel-le-bi-jeon", "Television", .home, 1,
             "텔레비전을 봐요.", "I watch television.",
             ["television", "tv_set", "tv"]),
        make("거울", "geo-ul", "Mirror", .home, 1,
             "거울을 봐요.", "I look in the mirror.",
             ["mirror"]),
        make("베개", "be-gae", "Pillow", .home, 1,
             "베개가 푹신해요.", "The pillow is soft.",
             ["pillow", "cushion"]),
        make("이불", "i-bul", "Blanket", .home, 1,
             "이불을 덮어요.", "I pull the blanket over me.",
             ["blanket", "duvet", "quilt"]),
        make("카펫", "ka-pet", "Carpet", .home, 2,
             "카펫이 따뜻해요.", "The carpet is warm.",
             ["carpet", "rug"]),
        make("화분", "hwa-bun", "Flowerpot", .home, 2,
             "화분에 물을 줘요.", "I water the plant pot.",
             ["flowerpot", "plant_pot", "planter", "vase"]),
        make("식물", "sing-mul", "Plant", .home, 2,
             "식물이 잘 자라요.", "The plant grows well.",
             ["houseplant", "plant", "foliage"]),
        make("꽃", "kkot", "Flower", .outdoors, 1,
             "꽃이 예뻐요.", "The flower is pretty.",
             ["flower", "blossom", "bouquet", "rose", "tulip"]),
        make("나무", "na-mu", "Tree", .outdoors, 1,
             "나무가 아주 높아요.", "The tree is very tall.",
             ["tree", "trees"]),
        make("사진", "sa-jin", "Photo", .home, 1,
             "사진을 찍어요.", "I take a photo.",
             ["photograph", "photo", "picture_frame"]),
        make("그림", "geu-rim", "Painting", .home, 1,
             "벽에 그림이 있어요.", "There is a painting on the wall.",
             ["painting", "drawing", "artwork"]),

        make("우산", "u-san", "Umbrella", .street, 1,
             "비가 와서 우산을 써요.", "It's raining, so I use an umbrella.",
             ["umbrella", "parasol"]),
        make("신발", "sin-bal", "Shoes", .street, 1,
             "신발이 편해요.", "The shoes are comfortable.",
             ["shoe", "shoes", "sneaker", "boot", "sandal"]),
        make("모자", "mo-ja", "Hat", .street, 1,
             "모자가 잘 어울려요.", "The hat suits you.",
             ["hat", "cap", "beanie"]),
        make("셔츠", "syeo-cheu", "Shirt", .home, 1,
             "셔츠가 하얘요.", "The shirt is white.",
             ["shirt", "t_shirt", "tshirt", "blouse"]),
        make("바지", "ba-ji", "Pants", .home, 1,
             "바지가 조금 길어요.", "The pants are a bit long.",
             ["pants", "trousers", "jeans"]),
        make("양말", "yang-mal", "Socks", .home, 1,
             "양말을 신어요.", "I put on socks.",
             ["sock", "socks"]),

        make("수건", "su-geon", "Towel", .bathroom, 1,
             "수건으로 손을 닦아요.", "I dry my hands with a towel.",
             ["towel", "hand_towel"]),
        make("비누", "bi-nu", "Soap", .bathroom, 1,
             "비누로 손을 씻어요.", "I wash my hands with soap.",
             ["soap", "soap_bar"]),
        make("칫솔", "chit-sol", "Toothbrush", .bathroom, 1,
             "칫솔을 바꿔야 해요.", "I need to change my toothbrush.",
             ["toothbrush"]),

        make("자동차", "ja-dong-cha", "Car", .street, 1,
             "자동차가 빨라요.", "The car is fast.",
             ["car", "automobile", "sedan", "suv", "vehicle"]),
        make("자전거", "ja-jeon-geo", "Bicycle", .street, 1,
             "자전거를 타요.", "I ride a bicycle.",
             ["bicycle", "bike", "cycle"]),
        make("버스", "beo-seu", "Bus", .street, 1,
             "버스를 기다려요.", "I'm waiting for the bus.",
             ["bus", "coach"]),

        make("개", "gae", "Dog", .outdoors, 1,
             "개가 아주 귀여워요.", "The dog is very cute.",
             ["dog", "puppy"]),
        make("고양이", "go-yang-i", "Cat", .outdoors, 1,
             "고양이가 자고 있어요.", "The cat is sleeping.",
             ["cat", "kitten"]),
        make("새", "sae", "Bird", .outdoors, 1,
             "새가 노래해요.", "The bird is singing.",
             ["bird"]),
        make("공", "gong", "Ball", .outdoors, 1,
             "공을 던져요.", "I throw the ball.",
             ["ball", "soccer_ball", "basketball"]),
        make("기타", "gi-ta", "Guitar", .home, 2,
             "기타를 배우고 있어요.", "I'm learning guitar.",
             ["acoustic_guitar", "guitar"]),
        make("피아노", "pi-a-no", "Piano", .home, 2,
             "피아노를 쳐요.", "I play the piano.",
             ["piano", "keyboard_instrument"]),
    ]

    private static func make(_ hangul: String,
                             _ romanization: String,
                             _ gloss: String,
                             _ room: Word.Room,
                             _ topikLevel: Int,
                             _ sentenceKorean: String,
                             _ sentenceEnglish: String,
                             _ aliases: [String]) -> CatalogEntry {
        CatalogEntry(
            word: Word(hangul: hangul,
                       romanization: romanization,
                       gloss: gloss,
                       room: room,
                       topikLevel: topikLevel,
                       sentence: .init(korean: sentenceKorean, english: sentenceEnglish)),
            aliases: aliases
        )
    }
}
