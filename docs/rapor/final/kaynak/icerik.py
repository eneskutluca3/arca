# -*- coding: utf-8 -*-
"""Arca final raporunun içeriği. build_final.py bu listeyi şablona döker.

Blok türleri:
  ("h1", metin)  ("h2", metin)  ("h3", metin)
  ("p", metin)              **kalın**, *italik*, [[sarı: deney sonrası doldurulacak]]
  ("ul", [madde, ...])      ("ol", [madde, ...])
  ("formul", metin)         ortalanmış formül satırı
  ("tablo", no, başlık, sütunlar, satırlar, genişlikler_cm, not | None)
  ("sekil", no, başlık, dosya, genişlik_cm, not | None)
"""

BASLIK_TR = "ARCA: ARTIRILMIŞ GERÇEKLİK İLE EŞYA ÖLÇÜMÜ VE 3B YERLEŞTİRME OPTİMİZASYONU TABANLI ARAÇ BAGAJI YÜKLEME ASİSTANI"
BASLIK_EN = ("Arca: A Car Trunk Loading Assistant Using Augmented Reality-Based Item Measurement "
             "and 3D Packing Optimization")

OZET = (
    "Bu projede, kişinin eşyalarını telefon kamerasıyla ölçüp aracını seçtiği ve eşyaların bagaja nasıl "
    "yerleştirileceğini üç boyutlu ve adım adım gösteren Arca adlı bir yükleme asistanı geliştirilmiştir. "
    "Sistem iki parçadan oluşur: Swift ile yazılmış bir iOS uygulaması ve Python ile yazılmış bir yerleştirme "
    "servisi. Uygulama, eşyanın üç alt köşesini ve bir üst köşesini ARKit ile işaretleyerek en, boy ve "
    "yüksekliği ölçer; A4 kâğıdı referans alınarak fotoğraftan ölçüm (homografi) ve elle giriş yedek "
    "yöntemlerdir. Uygulamaya 29 araç modelinin kaynaklı bagaj ölçüleri gömülmüştür; kullanıcı kendi bagajını da "
    "ölçebilir. Yerleştirme problemi, binek araç bagajına özgü kurallarla (tabanın en az %70'inin desteklenmesi, "
    "kırılgan ve yumuşak eşyanın üstüne yük konmaması, ağır eşyanın alta, dik eşyanın dik kalması, her eşyanın "
    "bagaj ağzından itilerek yüklenebilmesi) üç boyutlu kutu yerleştirme problemi olarak modellenmiştir. Çözüm "
    "için uç nokta ve maksimal boş alan kod çözücüleri benzetimli tavlamayla birleştirilmiş; bunlar kurallı bir "
    "CP-SAT modeli ve rastgeleleştirilmiş açgözlü dalışlarla birlikte paralel bir portföy olarak çalıştırılmıştır. "
    "Sığmayan eşyalar için kabin yeri, takas ve çıkarma önerileri, kullanıcının beğenmediği yerleşim için "
    "alternatifler ve yönlendirme sunulmaktadır. Deneylerde 15 eşyaya kadar plan en kötü 2,62 saniyede üretilmiş "
    "(hedef < 3 s), 60 küçük örnekte kesin çözüme göre hacim kullanımı farkı yalnızca geometri kurallarıyla 0,00 "
    "yüzde puan, tüm kurallarla üst sınıra göre ortalama 4,18 yüzde puan bulunmuştur (hedef < 10). Gerçek araç "
    "bagajlarıyla kurulan 10 senaryonun hepsinde kesin çözücünün üst sınırı kadar eşya kural ihlali olmadan "
    "yerleşmiştir. Telefonla ölçümde 11 gerçek eşyanın 90 kenar ölçümünde ortalama mutlak hata 0,64 cm "
    "(hedef < 3 cm), A4 kâğıtlı fotoğraf ölçümünde 0,89 cm bulunmuştur. [[Elle yüklemeyle karşılaştırma (H4) "
    "sonucu deneyden sonra eklenecektir.]]")
ANAHTAR = "3B kutu yerleştirme, artırılmış gerçeklik, benzetimli tavlama, kısıt programlama, mobil uygulama"

ABSTRACT = (
    "This project presents Arca, a loading assistant that lets users measure their luggage with a phone camera, "
    "select their car and see, in three dimensions and step by step, how the items should be placed in the trunk. "
    "The system consists of an iOS application written in Swift and a packing service written in Python. The "
    "application measures width, depth and height by marking three bottom corners and one top corner of an item "
    "with ARKit; photo-based measurement with an A4 sheet as reference (homography) and manual entry are fallback "
    "methods. Sourced trunk dimensions of 29 car models are embedded in the application, and users can also "
    "measure their own trunk. Packing is modelled as a three-dimensional bin packing problem with car-trunk "
    "specific rules (at least 70% base support, no load on fragile or soft items, heavy items below, upright items "
    "kept upright, every item loadable by pushing it in through the trunk opening). Extreme point and empty "
    "maximal space decoders are combined with simulated annealing and run as a parallel portfolio together with a "
    "rule-aware CP-SAT model and randomised greedy dives. For items that do not fit, the system suggests a cabin "
    "place, swaps or removals; users can also request alternative layouts and relocate items. In the experiments, "
    "plans for up to 15 items were produced in at most 2.62 seconds (target < 3 s). On 60 small instances the gap "
    "in volume utilisation to the exact solution was 0.00 percentage points with geometric rules only and 4.18 "
    "points on average with all rules, measured against an upper bound (target < 10). In all 10 scenarios built "
    "with real car trunks, as many items as the exact solver's upper bound were placed without any rule "
    "violation. For 90 edge measurements of 11 real items, the mean absolute error of phone measurement was "
    "0.64 cm (target < 3 cm), and 0.89 cm for A4-referenced photo measurement. [[The comparison with manual "
    "loading (H4) will be added after the experiment.]]")
KEYWORDS = "3D bin packing, augmented reality, simulated annealing, constraint programming, mobile application"

ONSOZ = [
    "Bu projenin her aşamasında yol gösteren, sorularımı sabırla yanıtlayan danışmanım Prof. Dr. Sevinç "
    "GÜLSEÇEN'e teşekkür ederim. Deneyler için zaman ayıran aileme ve arkadaşlarıma da teşekkür ederim.",
]

KISALTMALAR = [
    ("API", "Application Programming Interface (Uygulama Programlama Arayüzü)"),
    ("AR", "Augmented Reality (Artırılmış Gerçeklik)"),
    ("CP-SAT", "Constraint Programming - Satisfiability (Google OR-Tools kısıt programlama çözücüsü)"),
    ("CSV", "Comma-Separated Values (Virgülle Ayrılmış Değerler)"),
    ("DLT", "Direct Linear Transformation (Doğrudan Doğrusal Dönüşüm)"),
    ("EMS", "Empty Maximal Space (Maksimal Boş Alan)"),
    ("EP", "Extreme Point (Uç Nokta)"),
    ("GRASP", "Greedy Randomized Adaptive Search Procedure (Rastgeleleştirilmiş Açgözlü Uyarlamalı Arama)"),
    ("JSON", "JavaScript Object Notation"),
    ("LiDAR", "Light Detection and Ranging (Işıkla Mesafe Algılama)"),
    ("SA", "Simulated Annealing (Benzetimli Tavlama)"),
    ("TTS", "Text-to-Speech (Metinden Sese)"),
    ("YZ", "Yapay Zekâ"),
]

GOVDE = [
    # ------------------------------------------------------------------ 1
    ("h1", "1. GİRİŞ"),
    ("p", "Tatile çıkarken, taşınırken ya da büyük bir alışverişten sonra eşyalar bagaja çoğunlukla deneme-yanılmayla "
          "yerleştirilir. Eşyalar sığmadığında bagaj boşaltılıp yeniden doldurulur; ağır bir bavulun kırılgan bir "
          "kolinin üstünde kalması ise eşyaya zarar verir. Bu raporda, bu günlük problemi telefon kamerasıyla ölçüm, "
          "üç boyutlu yerleştirme optimizasyonu ve adım adım görsel yönlendirme ile çözen Arca adlı sistemin "
          "tasarımı, gerçekleştirilmesi ve değerlendirilmesi anlatılmaktadır. Arca adı Latincede sandık, kutu "
          "anlamına gelir."),
    ("h2", "1.1 Problemin Tanımı"),
    ("p", "Kişinin, yola çıkmadan önce eşyalarının kendi aracının bagajına sığıp sığmayacağını ve hangi sırayla, "
          "hangi yönde yerleştirilmesi gerektiğini öğrenebileceği pratik bir araç bulunmamaktadır. Problem üç "
          "parçalıdır:"),
    ("ol", [
        "**Ölçüm:** Eşyaların en, boy ve yüksekliği bilinmez; şerit metreyle ölçmek zahmetlidir.",
        "**Yerleştirme:** Eşyaların bagaja yerleştirilmesi üç boyutlu kutu yerleştirme problemidir ve NP-zordur "
        "(Martello vd., 2000). Bagajda buna fiziksel kurallar eklenir: eşya havada duramaz, kırılgan eşyanın "
        "üstüne yük konmaz, ağır eşya alta konur ve her eşya bagaj ağzından itilerek yerine ulaşabilmelidir.",
        "**Aktarım:** Bulunan plan, kişinin bagajın önünde uygulayabileceği bir sıraya ve anlaşılır bir "
        "gösterime dönüştürülmelidir.",
    ]),
    ("p", "Problem ölçülebilir biçimde şöyle tanımlanmıştır: n ≤ 15 eşya ve bir bagaj verildiğinde, kuralların "
          "hiçbirini çiğnemeden yerleşen eşya hacmini en büyükleyen bir plan, telefondan kabul edilebilir bir "
          "sürede (3 s) üretilmeli ve eşyalar ±3 cm doğrulukla ölçülebilmelidir."),
    ("h2", "1.2 Projenin Amacı ve Hedefleri"),
    ("p", "Projenin amacı, kullanıcının eşyalarını telefon kamerasıyla ölçebildiği, aracını seçtiği ve "
          "uygulamanın bu eşyaların bagaja sığıp sığmadığını, hangi sırayla ve hangi yönde yerleştirileceğini "
          "üç boyutlu ve adım adım gösterdiği bir yükleme asistanı geliştirmektir. Öneri formunda (Ek-1) tanımlanan "
          "ölçülebilir hedefler Tablo 1'de verilmiştir."),
    ("tablo", 1, "Projenin Ölçülebilir Hedefleri",
     ["Kod", "Hedef", "Başarı ölçütü"],
     [["H1", "Eşyaların artırılmış gerçeklikle ölçülmesi", "En uzun kenarı 20-80 cm olan eşyalarda ortalama mutlak hata < 3 cm"],
      ["H2", "Planın hızlı üretilmesi", "En fazla 15 eşya için plan < 3 s"],
      ["H3", "Planın kalitesi", "Küçük örneklerde kesin çözüme göre hacim kullanımı farkı < 10 yüzde puan"],
      ["H4", "Planın gerçekte işe yaraması", "En az 5 senaryoda planla yükleme ile elle yüklemenin karşılaştırılması"],
      ["H5", "Araç veritabanı ve kendi bagajını ölçme", "En az 20 araç modeli; kullanıcının bagajını aynı yöntemle ölçebilmesi"],
      ["H6", "Planın gösterimi ve öneriler", "3B adım adım plan; her sığmayan eşya için en az bir öneri"],
      ["Ek", "A4 referanslı fotoğrafla ölçüm", "Homografiyle ölçüm; hata benzetimle ve gerçek fotoğraflarla ölçülür"]],
     [1.4, 6.0, 8.6], None),
    ("h2", "1.3 Kapsam ve Kısıtlar"),
    ("p", "Kapsama giren konular: iOS uygulaması (ölçüm, eşya listesi, araç seçimi, 3B plan, yükleme modu), "
          "Python yerleştirme servisi, 29 araçlık bagaj veritabanı, kullanıcının kendi bagajını ölçmesi ve "
          "paylaşması, deneyler. Kapsam dışında kalanlar: yükleme sırasında canlı artırılmış gerçeklik "
          "yönlendirmesi, düzensiz şekilli eşyaların ayrıntılı modellenmesi (eşyalar dikdörtgen prizma kabul "
          "edilir) ve sürüş sırasındaki yük dinamiği."),
    ("p", "Kısıtlar:"),
    ("ul", [
        "**Donanım:** Testler LiDAR sensörü olmayan bir iPhone 13 ile yapılmıştır; ölçüm, ARKit'in kameradan "
        "bulduğu yüzeylere dayanır.",
        "**Araç erişimi:** Sürekli erişilebilen bir araç olmadığı için H4, Dacia Duster bagajının gerçek boyutlu "
        "bir düzeneğinde yapılmıştır.",
        "**Bagaj modeli:** Bagaj, dikdörtgen bir ana hacim ve engel kutularıyla (tekerlek davlumbazları) "
        "modellenir. Eğik arka koltuk sırtlığı, sedan bagaj ağzının darlığı ve taban altı bölmesi modelde yoktur.",
        "**Süre:** Proje tek kişilik ve tek dönemliktir (Kasım-Aralık 2026).",
    ]),
    ("h2", "1.4 Raporun Organizasyonu"),
    ("p", "Bölüm 2'de ilgili çalışmalar incelenmektedir. Bölüm 3'te gereksinimler, Bölüm 4'te sistemin mimarisi, "
          "veri ve modül tasarımı verilmektedir. Bölüm 5'te ölçüm ve yerleştirme algoritmalarının matematiği ve "
          "gerçekleştirilmesi, Bölüm 6'da testler ve deney sonuçları anlatılmaktadır. Bölüm 7'de sonuçlar, "
          "karşılaşılan güçlükler ve gelecek çalışmalar tartışılmaktadır."),

    # ------------------------------------------------------------------ 2
    ("h1", "2. LİTERATÜR ÖZETİ"),
    ("p", "Proje üç alanın kesişimindedir: üç boyutlu kesme ve yerleştirme problemleri, bu problemlerde gerçek "
          "hayattan gelen kısıtlar ve mobil cihazlarla nesne ölçümü."),
    ("h2", "2.1 İlgili Çalışmalar"),
    ("h3", "2.1.1 Üç boyutlu kutu yerleştirme"),
    ("p", "Kesme ve yerleştirme problemleri, amaç ve eşya çeşitliliğine göre sınıflandırılmıştır (Wäscher vd., "
          "2007). Bu projedeki problem, tek bir kaba (bagaja) değeri hacmi olan eşyalardan olabildiğince çoğunu "
          "yerleştirmeyi amaçladığı için bu sınıflandırmada tek kaplı yerleştirme (knapsack) türündedir. Martello "
          "vd. (2000) üç boyutlu kutu yerleştirme için kesin bir dal-sınır yöntemi önermiş ve problemin NP-zor "
          "olduğunu vurgulamıştır; bu nedenle pratik boyutlarda sezgisel yöntemler kullanılır."),
    ("p", "Crainic vd. (2008), yerleştirilen her kutunun köşelerinden aday konumlar (uç noktalar) üreten ve bu "
          "noktaları diğer kutulara doğru izdüşüren uç nokta sezgiselini önermiştir; yöntem hızlıdır ve "
          "kutuları duvarlara ve birbirine yaslar. Lai ve Chan (1997) boş hacmi birbiriyle örtüşebilen en büyük "
          "boş kutular olarak tutan fark işlemini tanımlamış; Parreño vd. (2008) ve Gonçalves ile Resende (2013) "
          "bu maksimal boş alan (EMS) gösterimini yükleme sezgisellerinde kullanmıştır. Bu iki gösterim, Arca'da "
          "eşya sırasını ve yönünü bir plana dönüştüren kod çözücüler olarak kullanılmıştır."),
    ("p", "Sezgisel kod çözücüler, hangi sırayla eşya verildiğine çok duyarlıdır. Kirkpatrick vd. (1983) "
          "benzetimli tavlamayı, kötüleşen adımları belirli bir olasılıkla kabul ederek yerel optimumdan kaçan bir "
          "arama yöntemi olarak tanımlamıştır. Feo ve Resende (1995) açgözlü seçimi rastgeleleştirip tekrarlayan "
          "GRASP yöntemini; Burke vd. (2004) ise önce boşluğu seçip onu en iyi dolduran parçayı arayan "
          "en-iyi-uyum (best-fit) yerleştirmesini önermiştir. Kısıt programlama tarafında Google OR-Tools'un "
          "CP-SAT çözücüsü (Google, t.y.), küçük örneklerde kesin çözüm ve en iyiliğin kanıtını verebilmektedir."),
    ("h3", "2.1.2 Gerçek hayattan gelen kısıtlar"),
    ("p", "Bischoff ve Ratcliff (1995), konteyner yüklemede yalnızca hacmin yetmediğini; yük kararlılığı, ağırlık "
          "dağılımı, üst üste koyma sınırları ve yükleme sırası gibi kısıtların gerçek uygulamada belirleyici "
          "olduğunu göstermiştir. Bortfeldt ve Wäscher (2013) bu kısıtları sınıflandıran kapsamlı bir derleme "
          "sunmuştur. Arca'daki kurallar bu sınıflandırmadaki destek (kararlılık), yük taşıma (kırılgan ve "
          "yumuşak eşya), ağırlık ve yükleme sırası kısıtlarının binek araç bagajına uyarlanmış hâlidir."),
    ("h3", "2.1.3 Otomotivde bagaj yerleştirme"),
    ("p", "Otomotiv sektöründe bagaj hacmi, standart boyutlu kutuların bagaja kaç tanesinin sığdığıyla ölçülür. "
          "Eisenbrand vd. (2005) bu ölçümü otomatikleştiren yerleştirme algoritmaları geliştirmiştir; ancak "
          "çalışma araç üreticilerine yöneliktir ve kullanıcının gerçek eşyalarını ele almaz. Dacia'nın "
          "artırılmış gerçeklik uygulaması, eşyaların bir aracın bagajına sanal olarak elle yerleştirilmesine izin "
          "verir (Barrow, 2025); eşyaları ölçmez ve yerleşimi hesaplamaz. Kumar (2018) bagaja yönlendirmeli "
          "yerleştirme fikrini bir tasarım yarışmasında konsept olarak sunmuştur; çalışan ve değerlendirilmiş bir "
          "sistem yayımlanmamıştır."),
    ("h3", "2.1.4 Mobil cihazlarla ölçüm"),
    ("p", "Apple'ın ARKit çerçevesi (Apple, t.y.), kameradan ve hareket sensörlerinden cihazın konumunu izler ve "
          "yatay yüzeyleri bulur; ekrandaki bir noktadan gönderilen ışının bu yüzeylerle kesiştiği nokta dünya "
          "koordinatlarında metre cinsinden elde edilir. Bilinen boyutlu bir düzlemsel nesneyle fotoğraftan ölçüm "
          "ise iki düzlem arasındaki projektif dönüşüme (homografi) dayanır; dönüşüm dört nokta eşlemesinden "
          "doğrudan doğrusal dönüşümle (DLT) bulunur ve normalleştirme sayısal kararlılığı artırır (Hartley ve "
          "Zisserman, 2004)."),
    ("h2", "2.2 Mevcut Yaklaşımların Karşılaştırılması"),
    ("tablo", 2, "Mevcut Yaklaşımların Arca ile Karşılaştırılması",
     ["Çalışma / sistem", "Eşyayı ölçer", "Gerçek araç bagajı", "Otomatik plan", "Bagaj kuralları", "Değerlendirme"],
     [["Konteyner yükleme sezgiselleri (Crainic vd., 2008; Parreño vd., 2008)", "Hayır", "Hayır (konteyner)", "Evet", "Kısmen", "Kıyas örnekleri"],
      ["Bagaj hacmi ölçümü (Eisenbrand vd., 2005)", "Hayır (standart kutu)", "Evet (CAD)", "Evet", "Hayır", "Üretici ölçümü"],
      ["Dacia AR uygulaması (Barrow, 2025)", "Hayır", "Tek model", "Hayır (elle)", "Hayır", "Yok"],
      ["Yönlendirmeli bagaj konsepti (Kumar, 2018)", "Hayır", "Konsept", "Konsept", "Belirtilmemiş", "Yok"],
      ["**Arca (bu proje)**", "Evet (AR, A4)", "29 model + kendi bagajı", "Evet (< 3 s)", "Evet (8 kural)", "Kesin çözüm, senaryo, elle karşılaştırma"]],
     [4.6, 2.0, 2.4, 2.0, 2.0, 3.0], None),
    ("h2", "2.3 Değerlendirme"),
    ("p", "Literatürdeki güçlü yerleştirme yöntemleri kurumsal kullanıma (konteyner, kamyon) yöneliktir ve ölçülerin "
          "elle girilmesini gerektirir. Binek araç tarafındaki çalışmalar ise ya üreticiye yöneliktir ya da "
          "yerleşimi kullanıcıya bırakır. Eşyaları telefonla ölçen, desteklenen araçların ve kullanıcının kendi "
          "bagajının ölçüleriyle otomatik ve kurallı bir plan üreten ve bunu ölçülebilir biçimde değerlendiren bir "
          "sistem bulunamamıştır. Projenin katkısı, bilinen yöntemleri (uç nokta, EMS, benzetimli tavlama, CP-SAT, "
          "homografi) bu kullanım için bir araya getirmek, bagaja özgü kuralları tanımlamak ve sonucu kesin "
          "çözücüye ve elle yüklemeye karşı ölçmektir."),

    # ------------------------------------------------------------------ 3
    ("h1", "3. GEREKSİNİM ANALİZİ"),
    ("p", "Sistemin tek kullanıcı profili, aracına eşya yükleyecek sürücüdür: teknik bilgisi gerekmez, telefonu "
          "elinde bagajın önündedir. Diğer paydaşlar, araç ölçülerini paylaşan topluluk kullanıcıları ve araç "
          "veritabanını güncelleyen bakımcıdır."),
    ("h2", "3.1 Fonksiyonel Gereksinimler"),
    ("tablo", 3, "Fonksiyonel Gereksinimler",
     ["Kod", "Gereksinim", "Öncelik", "Hedef"],
     [["FG-01", "Kullanıcı bir eşyayı telefon kamerasıyla ölçebilmelidir (3 alt köşe + 1 üst köşe).", "Yüksek", "H1"],
      ["FG-02", "Kullanıcı bir eşyayı A4 kâğıdı referans alınarak fotoğraftan ölçebilmeli ya da ölçüleri elle girebilmelidir.", "Orta", "Ek"],
      ["FG-03", "Eşyaya ağırlık, kırılgan, üstüne yük alabilir mi, dik durmalı, yumuşak, şekil alabilir, kapağa yakın ve öncelik bilgisi girilebilmelidir.", "Yüksek", "H4"],
      ["FG-04", "Kullanıcı aracını hazır veritabanından seçebilmelidir.", "Yüksek", "H5"],
      ["FG-05", "Kullanıcı kendi bagajını kamerayla ölçüp kaydedebilmeli, isterse toplulukla paylaşabilmelidir.", "Orta", "H5"],
      ["FG-06", "Sistem, kuralların hiçbirini çiğnemeyen ve yerleşen hacmi en büyükleyen bir plan üretmelidir.", "Yüksek", "H2, H3"],
      ["FG-07", "Plan 3B olarak, her adımda bir eşya olacak biçimde gösterilmelidir.", "Yüksek", "H6"],
      ["FG-08", "Sığmayan her eşya için kabin yeri, takas ya da çıkarma önerisi sunulmalıdır.", "Yüksek", "H6"],
      ["FG-09", "Kullanıcı farklı yerleşimler isteyebilmeli ve bir eşyanın yerini yönlendirebilmelidir.", "Orta", "H6"],
      ["FG-10", "Kullanıcı dışarıda kalan bir eşya için \"bu bagajda olmalı\" diyebilmelidir.", "Orta", "H6"],
      ["FG-11", "Yükleme modu, adımları tam ekranda ve sesli okuyarak göstermelidir.", "Düşük", "H6"],
      ["FG-12", "Ölçüm verisi deney için CSV olarak dışa aktarılabilmelidir.", "Orta", "H1"]],
     [1.5, 10.2, 1.8, 2.5], None),
    ("h2", "3.2 Fonksiyonel Olmayan Gereksinimler"),
    ("tablo", 4, "Fonksiyonel Olmayan Gereksinimler",
     ["Kod", "Gereksinim", "Ölçüt"],
     [["FOG-01", "Performans", "15 eşyaya kadar plan < 3 s (H2)"],
      ["FOG-02", "Doğruluk", "Ölçüm hatası < 3 cm (H1); kesin çözüme fark < 10 puan (H3)"],
      ["FOG-03", "Güvenilirlik", "Dönen her plan bağımsız kural denetiminden geçer; ihlalli plan gösterilmez"],
      ["FOG-04", "Kullanılabilirlik", "Teknik bilgi gerektirmeyen Türkçe arayüz; her adımda tek eşya; insan diliyle konum tarifi"],
      ["FOG-05", "Gizlilik", "Kamera görüntüsü kaydedilmez, yalnız sayısal ölçüler saklanır; kişisel veri işlenmez"],
      ["FOG-06", "Bakım kolaylığı", "Otomatik testler; araç verisi tek kaynaktan (CSV) üretilir; her kayıtta kaynak bağlantısı"],
      ["FOG-07", "Taşınabilirlik", "Servis, işlemci çekirdek sayısına göre işçi sayısını ayarlar; OR-Tools yoksa o yöntem atlanır"]],
     [1.7, 3.6, 10.7], None),
    ("h2", "3.3 Kullanım Senaryoları (Use Case)"),
    ("p", "Tek aktör (sürücü) için temel kullanım senaryoları aşağıdadır."),
    ("ul", [
        "**KS-1 Eşya ölçme:** Kullanıcı + → Kamerayla ölç'e basar. Nişangah yeşile dönünce eşyanın üç alt köşesini, "
        "sonra beliren dikey çizgi boyunca üst köşesini işaretler. Ekranda eşyanın tel çerçevesi çizilir; kullanıcı "
        "ölçüyü onaylar, eşyaya ad ve özellik verir. Yüzey bulunamazsa A4 kâğıtla ölçüm ya da elle giriş kullanılır.",
        "**KS-2 Araç seçme:** Kullanıcı marka ve modeli arar ve seçer. Aracı listede yoksa bagajını kamerayla ölçer "
        "(davlumbaz iç yüzleri, koltuk dibi, taban ucu, raf altı ve isteğe bağlı en geniş yer); isterse aracı "
        "toplulukla paylaşır.",
        "**KS-3 Plan alma:** Kullanıcı Plan'a basar. Uygulama eşyaları ve bagajı servise gönderir; plan 3B olarak "
        "gelir. Kullanıcı adımlar arasında ilerler ya da animasyonu oynatır; sığmayan eşyaların öneri kartlarını görür.",
        "**KS-4 Planı değiştirme:** Kullanıcı Başka yerleşim göster ile alternatifleri görür, bir eşyayı seçip "
        "Yerini değiştir menüsünden \"daha öne\", \"daha alta\", \"bu konuma koyma\" ya da \"kabine alacağım\" der; "
        "dışarıda kalan bir eşya için Bu bagajda olmalı der. Değişiklikten sonra ne değiştiği yazılır; Geri al "
        "önceki plana döner.",
        "**KS-5 Yükleme:** Kullanıcı Yükle'ye basar; tam ekran yükleme modunda her adım büyük gösterilir ve sesli "
        "okunur.",
    ]),
    ("h2", "3.4 Fizibilite ve Risk Analizi"),
    ("p", "**Teknik fizibilite:** ARKit, SceneKit ve RealityKit iOS ile birlikte gelir; yerleştirme için açık kaynak "
          "ve ücretsiz araçlar (Python, FastAPI, OR-Tools) yeterlidir. **Ekonomik fizibilite:** Ek maliyet yoktur; "
          "mevcut iPhone 13 ve MacBook Air kullanılmıştır, Apple geliştirici hesabının ücretsiz katmanı cihaza "
          "yükleme için yeterlidir. **Zaman fizibilitesi:** İş haftalık sprintlere bölünmüş ve en riskli işler "
          "(ölçüm, uçtan uca bağlantı) ilk haftalara konmuştur. Riskler ve alınan önlemler Tablo 5'te verilmiştir."),
    ("tablo", 5, "Riskler ve Önlemler",
     ["Risk", "Olasılık / etki", "Önlem ve sonuç"],
     [["LiDAR'sız telefonda AR ölçümünün ±3 cm'yi tutturamaması", "Yüksek / yüksek",
       "Ekran ortası nişangah, zemin düzleminin ilk köşede sabitlenmesi, son 6 karenin ortalaması, dikey çizgiyle yükseklik; yedek olarak A4 ölçümü ve elle giriş"],
      ["Sezgisel aramanın yerel optimuma takılması", "Orta / yüksek",
       "Benzetimli tavlama; arama uzayına yön ve kod çözücü eklendi; paralel portföy"],
      ["Bagaj iç ölçülerinin bulunamaması", "Yüksek / orta",
       "Üretici belgeleri; her kayıtta kaynak türü; kullanıcının kendi bagajını ölçmesi"],
      ["Araç erişiminin olmaması", "Yüksek / orta", "H4 gerçek boyutlu test düzeneğinde"],
      ["Telefon-Mac bağlantısı (yerel ağ izni)", "Orta / yüksek", "Ayarlar ekranında sunucu adresi ve bağlantı testi"],
      ["Takvim baskısı", "Orta / orta", "Haftalık sprint, karar kaydı, deney betiklerinin önceden hazırlanması"]],
     [5.2, 2.6, 8.2], None),

    # ------------------------------------------------------------------ 4
    ("h1", "4. SİSTEM TASARIMI"),
    ("p", "Arca, istemci-sunucu yapısında iki ana bileşenden oluşur (Şekil 1). Ağır hesaplama (yerleştirme) "
          "çok çekirdekli bir bilgisayarda çalışan servise, ölçüm ve gösterim ise telefona verilmiştir. Bu ayrım, "
          "algoritmanın Python'un bilimsel kütüphaneleriyle (OR-Tools) geliştirilmesini ve deneylerin uygulamadan "
          "bağımsız, tekrarlanabilir biçimde çalıştırılmasını sağlamıştır."),
    ("h2", "4.1 Sistem Mimarisi"),
    ("sekil", 1, "Arca Sistem Mimarisi", "fig/sistem_semasi.png", 16.0,
     "iOS uygulaması eşya ve bagaj bilgisini JSON olarak servise gönderir; servis planı, önerileri ve istenirse "
     "alternatifleri döndürür. CP-SAT kesin çözümü yalnız değerlendirmede üst sınır olarak kullanılır; kurallı "
     "CP-SAT modeli ise uygulamadaki portföyün bir üyesidir."),
    ("p", "Servisin dış arayüzü Tablo 6'da verilmiştir. Tüm ölçüler santimetre ve kilogramdır. Koordinat sistemi: "
          "x bagaj genişliği (soldan sağa), y derinlik (0 = arka koltuk, D = bagaj ağzı), z yüksekliktir. Bu seçimle "
          "(z, y, x) sırasına göre küçük olan konum \"alçakta, arkada, solda\" demektir ve plandaki adım sırası "
          "aynı zamanda yükleme sırasıdır."),
    ("tablo", 6, "Yerleştirme Servisinin Uç Noktaları",
     ["Uç nokta", "Girdi", "Çıktı"],
     [["GET /health", "-", "Servisin durumu"],
      ["POST /pack", "Bagaj (W, D, H, engeller), eşyalar (boyut, ağırlık, kurallar, yönlendirme), süre sınırı, istenen alternatif sayısı, önceki plan",
       "Adım sıralı yerleşimler, sığmayanlar, öneriler, alternatifler, kabine alınanlar, hacim kullanımı, süre"],
      ["GET /vehicles/community", "-", "Topluluk araçları (doğrulama durumu ve onay sayısıyla)"],
      ["POST /vehicles/community", "Araç ölçüleri, kasa tipi, ölçü dayanağı, cihaz kimliği", "Kayıt ya da gerekçeli ret / uyarı (409)"],
      ["POST /vehicles/community/{id}/onayla, /sikayet", "Cihaz kimliği", "Güncel onay ve şikâyet sayısı"]],
     [4.4, 6.0, 5.6], None),
    ("h2", "4.2 Veri Tabanı Tasarımı"),
    ("p", "Sistemde üç veri deposu vardır:"),
    ("ul", [
        "**Araç veritabanı (SQLite, uygulamaya gömülü, salt okunur):** Tek doğru kaynak data/vehicles.csv dosyasıdır; "
        "python -m arca.vehicles build komutu dosyayı doğrulayıp SQLite'a çevirir. Her kayıtta kaynak bağlantısı, "
        "kaynak türü ve erişim tarihi tutulur (Tablo 7).",
        "**Eşya listesi (cihazda, JSON):** Ölçülen eşyalar ve özellikleri, H1 deneyi için şerit metre değerleri ve "
        "ölçüm yöntemi.",
        "**Topluluk araçları (serviste, JSON):** Paylaşılan araçlar, doğrulama durumu, onaylayan ve şikâyet eden "
        "cihaz kimlikleri. Dosyaya yazma bir kilitle korunur.",
    ]),
    ("tablo", 7, "Araç Veritabanı Tablosunun Alanları",
     ["Alan", "Açıklama"],
     [["id, marka, model, kasa, yillar", "Kimlik; kasa ∈ {hatchback, sedan, suv, station, mpv}"],
      ["uzunluk_cm", "Taban uzunluğu (arka koltuk sırtından bagaj ağzına), D"],
      ["genislik_dar_cm", "Tekerlek davlumbazları arası genişlik, W (en dar yer)"],
      ["genislik_max_cm", "En geniş yer (davlumbazların önü ve arkası); yan cepler bundan modellenir"],
      ["yukseklik_cm, yukseklik_tanimi", "H ve tanımı (raf altı, bagaj ağzı ya da üreticinin yükleme yüksekliği)"],
      ["hacim_l", "Üreticinin bildirdiği bagaj hacmi (litre)"],
      ["kaynak_turu, kaynak_url, erisim_tarihi, not", "Verinin dayanağı ve izlenebilirlik"]],
     [5.2, 10.8], None),
    ("p", "Bagaj, W × D × H boyutlu bir ana kutu ve engel kutularıyla temsil edilir. En geniş yer verildiğinde "
          "(genislik_max > genislik_dar + 2 cm) bagaj genişliği en geniş yer kabul edilir ve tekerlek "
          "davlumbazları iki yanda engel kutusu olarak eklenir; böylece davlumbazların önündeki ve arkasındaki yan "
          "cepler kullanılabilir. Bagajın üst sınırı kasa tipine göre çizilir: sedanda kapak, station'da örtü, "
          "MPV'de açık, diğerlerinde raf."),
    ("h2", "4.3 Modül / Sınıf Tasarımı"),
    ("p", "Servis, birbirine az bağımlı modüllere ayrılmıştır (Tablo 8). Kural denetimi tek bir işlevde "
          "(packing.is_valid_position) toplanmıştır; tüm kod çözücüler bu işlevi kullanır. quality.py ise "
          "yerleştirme kodunu hiç çağırmadan, aynı kuralları bağımsız olarak yeniden denetler."),
    ("tablo", 8, "Yerleştirme Servisinin Modülleri",
     ["Modül", "Sorumluluk"],
     [["models.py", "Box, Item, Trunk, Placement, PackingResult; eşyanın izinli yönleri, sıkıştırılabilir ve şekil alabilen varyantları"],
      ["packing.py", "Uç nokta kod çözücüsü, kurallar (1-8) ve kullanıcı yönlendirmesi denetimi, başlangıç sırası"],
      ["ems.py", "Maksimal boş alan kod çözücüsü (fark işlemi)"],
      ["local_search.py", "Benzetimli tavlama; amaç fonksiyonu ve doğallık ölçütü"],
      ["dive.py", "Rastgeleleştirilmiş açgözlü dalışlar (konum öncelikli, temas puanı)"],
      ["cpsat_rules.py, exact.py", "Kurallı CP-SAT modeli (uygulamada) ve yalnız geometri modeli (deneylerde üst sınır)"],
      ["portfolio.py", "Yöntemleri ayrı işlemci çekirdeklerinde paralel çalıştırıp en iyi planı seçer"],
      ["alternatives.py", "Alternatif plan adayları, görünür fark ölçüsü, önceki plana en yakın plan, onarım"],
      ["suggest.py", "Sığmayanlar için kabin yeri, takas ve çıkarma önerileri"],
      ["quality.py", "Algoritmadan bağımsız kural ve doğallık denetimi"],
      ["vehicles.py, community.py", "Araç veritabanı üretimi; topluluk araçlarının doğrulanması ve oylanması"],
      ["api.py", "FastAPI uç noktaları, istek/yanıt şemaları"]],
     [4.2, 11.8], None),
    ("p", "iOS uygulaması SwiftUI ekranlarından ve bunların kullandığı model ve servis katmanından oluşur "
          "(Tablo 9). Ölçüm geometrisi (Geometry, Homography) arayüzden ayrı tutulmuş ve birim testleriyle "
          "doğrulanmıştır."),
    ("tablo", 9, "iOS Uygulamasının Ana Bileşenleri",
     ["Dosya", "Sorumluluk"],
     [["MeasureView, Geometry", "AR ölçüm ekranı; ışın-düzlem kesişimi, dikey doğruya en yakın nokta, boyut hesabı"],
      ["PhotoMeasureView, Homography", "A4 referanslı fotoğrafla ölçüm; normalleştirilmiş DLT"],
      ["Models, ItemListView, ItemFormView", "Eşya modeli ve kalıcılığı, liste, doluluk çubuğu, özellik formu, H1 CSV dışa aktarımı"],
      ["VehicleDatabase, VehiclePickerView, UserVehicles, TrunkMeasureView", "Araç veritabanı, araç seçimi, kendi bagajını ölçme, topluluk paylaşımı ve oylama"],
      ["PackService, PlanModels", "Servisle iletişim (JSON), plan modeli, eşya işaretleri, yönlendirme"],
      ["PlanView, TrunkScene", "3B plan ekranı (SceneKit): bagaj, eşya türlerine göre modeller, animasyon, alternatifler, yerini değiştir menüsü"],
      ["LoadingModeView", "Tam ekran, sesli yükleme modu"],
      ["SettingsView", "Sunucu adresi, bağlantı testi, bagaj ayarları"]],
     [6.0, 10.0], None),
    ("h2", "4.4 Kullanıcı Arayüzü Tasarımı"),
    ("p", "Arayüz, bagajın önünde tek elle kullanılacak biçimde tasarlanmıştır. Ana ekran eşya listesidir; üstte "
          "seçili araç ve eşyaların bagaj hacmine oranını gösteren doluluk çubuğu, altta Plan düğmesi bulunur. "
          "Plan ekranında bagaj ve eşyalar 3B gösterilir: eşyalar türlerine göre (bavul, spor çantası, koli, "
          "poşet) farklı modellenmiştir; her adımda yerleşen eşya vurgulanır ve konumu insan diliyle tarif edilir "
          "(ör. \"sol arkaya, tabana, yatık\"). Eşyaların üzerinde kırılgan, dik, ağır, öncelikli, bastırarak "
          "konacak ve şekil alır işaretleri vardır. Tasarım kararları kullanıcı geri bildirimiyle şekillenmiştir: "
          "laptop çantasının ezilmemesi gerektiği gözlemi yumuşak eşya kuralını, beğenilmeyen yerleşimler "
          "alternatif ve yönlendirme özelliklerini doğurmuştur."),
    ("p", "Son haftada arayüz sadeleştirilmiştir: her temada nötr bir zemin ve tek bir vurgu rengi kullanılır; liste "
          "ikonları tek renktir; uyarı rengi yalnız gerçek sorunlarda (bagaj dolmak üzere, eşya sığmadı) görünür ve "
          "temanın kendi renginin koyu tonudur. Kullanıcı beş hazır tema (Siyah beyaz, Grafit, Orman, Lacivert, "
          "Pembe) arasından seçebilir ya da bir renk çubuğunda kaydırarak kendi rengini belirler; seçim anında tüm "
          "uygulamaya, 3B plandaki eşya renkleri dahil, uygulanır. Görünüm açık, koyu ya da telefona göre "
          "seçilebilir. Logo yalnız renkleri güncellenerek gece laciverti zemine alınmış, ARCA yazısı harf "
          "iskeletinden çizilerek her boyutta okunur hâle getirilmiştir. Açılış animasyonunda stop lambaları yanarken "
          "motor çalışmasını andıran bir titreşim verilir; uygulama içinde titreşim yalnız ölçüm noktası alındığında, "
          "ölçüm ve plan tamamlandığında, sığmayan eşya olduğunda ve yükleme bittiğinde kullanılır."),
    ("p", "[[Buraya uygulamanın eşya listesi, ölçüm, 3B plan ve yükleme modu ekran görüntüleri şekil olarak "
          "eklenecek.]]"),

    # ------------------------------------------------------------------ 5
    ("h1", "5. GERÇEKLEŞTİRME"),
    ("h2", "5.1 Kullanılan Teknolojiler ve Araçlar"),
    ("tablo", 10, "Kullanılan Teknolojiler",
     ["Katman", "Teknoloji", "Kullanım"],
     [["iOS uygulaması", "Swift, SwiftUI, iOS 27.2+", "Arayüz ve uygulama mantığı"],
      ["Ölçüm", "ARKit, RealityKit", "Dünya izleme, yatay düzlem bulma, ışın izleme, ölçüm görselleri"],
      ["3B gösterim", "SceneKit", "Bagaj ve eşya modelleri, yükleme animasyonu"],
      ["Ses", "AVSpeechSynthesizer", "Yükleme modunda Türkçe sesli anlatım"],
      ["Servis", "Python 3, FastAPI, Pydantic, Uvicorn", "REST arayüzü ve şema doğrulama"],
      ["Optimizasyon", "Google OR-Tools CP-SAT", "Kurallı yerleştirme ve kesin çözüm"],
      ["Veri", "SQLite, CSV, JSON", "Araç veritabanı, deney verileri, eşya listesi"],
      ["Test", "XCTest, pytest/unittest", "34 iOS ve 94 Python otomatik testi"],
      ["Geliştirme", "Xcode, Git, GitHub, Claude (Anthropic)", "Derleme, sürüm kontrolü, YZ destekli kodlama"]],
     [3.4, 5.4, 7.2], None),
    ("h2", "5.2 Geliştirme Süreci"),
    ("p", "Proje, bir haftalık sprintlerle çevik biçimde yürütülmüştür. En riskli işler (AR ölçüm, telefon-servis "
          "bağlantısı) ilk sprintlere konmuş; her sprint sonunda çalışan bir çıktı hedeflenmiştir. Kararlar "
          "gerekçeleriyle depodaki karar kaydına (docs/PLAN.md) yazılmıştır. Kod Git ile sürümlenmiş ve GitHub'daki "
          "özel depoya gönderilmiştir (yaklaşık 100 kayıt). Python tarafında yaklaşık 2.800, Swift tarafında "
          "yaklaşık 5.600 satır kod yazılmıştır."),
    ("tablo", 11, "Sprintler ve Çıktıları",
     ["Dönem", "Çıktı"],
     [["6-15 Kasım", "Kurulum; AR ölçüm ekranı; uç nokta sezgiseli; kurallar; benzetimli tavlama; CP-SAT modeli; H2 ve H3 ilk sonuçları"],
      ["16-22 Kasım", "3B plan ve animasyon; telefon-servis bağlantısı; öncelik ve öneri motoru; 22 araçlık veritabanı; kendi bagajını ölçme; A4 homografi ölçümü; ara rapor (19 Kasım)"],
      ["23-30 Kasım", "EMS kod çözücüsü, dalışlar, paralel portföy, kurallı CP-SAT; sıkıştırılabilir yumuşak eşya; çok dolu bagaj deneyleri"],
      ["1-8 Aralık", "Yükleme modu; kırılgan eşyada üstüne yük seçeneği; kasa tipine göre bagaj üstü; topluluk araçları ve doğrulama; AR ölçüm v4; deney kılavuzu"],
      ["9-14 Aralık", "Alternatif yerleşimler ve yönlendirme; yan cepler; \"bu bagajda olmalı\"; şekil alabilen eşyalar; H2 ve H3'ün son sürümle yeniden ölçülmesi"],
      ["14-17 Aralık", "H1 ve A4 deneyleri (14 Aralık); kayıtlı eşyalar, seçerek ekleme, açılış ekranı; arayüz sadeleştirme, temalar ve renk seçici, logo, titreşimler (16 Aralık); H4 deneyi (17 Aralık)"]],
     [3.0, 13.0], None),
    ("p", "**Yapay zekâ kullanım beyanı (Kurallar 2.5 ve 9.3).** Projede üretken yapay zekâ aracı olarak Claude "
          "(Anthropic) kod yazımında, birim testlerinde, hata ayıklamada, deney betiklerinde ve rapor taslağında "
          "yardımcı araç olarak kullanılmıştır. Gereksinimler ve tasarım kararları, uygulamanın cihaz ve "
          "simülatörde denenmesi, ölçümler ve sonuçların kontrolü öğrenci tarafından yapılmıştır; birçok kural "
          "ve özellik (yumuşak eşya kuralı, öncelik, alternatif yerleşimler, şekil alabilen eşyalar) öğrencinin "
          "denemelerdeki gözlemlerinden doğmuştur. Her kullanım, tarihi, YZ'nin yaptığı ve öğrencinin yaptığı ya "
          "da kontrol ettiği iş ayrı sütunlarda olacak biçimde docs/YZ_GUNLUGU.md dosyasında kayıt altındadır."),
    ("h2", "5.3 Önemli Modüllerin Gerçekleştirilmesi"),
    ("h3", "5.3.1 Artırılmış gerçeklikle eşya ölçümü"),
    ("p", "ARKit dünya koordinatları metre cinsindendir ve y ekseni yerçekimine göre yukarı bakar. Kullanıcı ekranın "
          "ortasındaki nişangahı eşyanın köşelerine getirir. İlk ölçüm sürümlerinde her köşe için ARKit'in "
          "bulduğu yüzeye ışın gönderilmiş; desensiz yüzeylerde yüzeyin geç bulunması ve köşeden köşeye birkaç "
          "santimetre değişmesi hataya yol açmıştır. Son sürümde (v4) zemin, ilk köşede bir kez sabitlenir "
          "(y = y₀) ve sonraki alt köşeler kamera ışınının bu yatay düzlemle kesişiminden bulunur:"),
    ("formul", "t = (y₀ − o_y) / d_y ,    P = o + t·d    (t > 0)"),
    ("p", "Burada o kameranın konumu, d nişangah ışınının yönüdür; |d_y| küçükse ışın düzleme neredeyse paraleldir "
          "ve nokta kabul edilmez. En ve boy, alt köşeler arasındaki yatay uzaklıktır; böylece küçük yükseklik "
          "gürültüsü en ve boya karışmaz:"),
    ("formul", "en = 100·√((x₂ − x₁)² + (z₂ − z₁)²) ,    boy = 100·√((x₃ − x₂)² + (z₃ − z₂)²)   [cm]"),
    ("p", "Üst köşe havada olduğu için ışın bir yüzeye çarpmaz. Üçüncü alt köşeden yukarı doğru bir dikey doğru "
          "(a + s·u, u = (0, 1, 0)) çizilir ve kamera ışınına bu doğru üzerindeki en yakın nokta alınır. İki "
          "doğrunun en yakın noktaları için w = a − o, b = u·d, c = d·d, e = d·w, f = u·w olmak üzere:"),
    ("formul", "s = (b·e − c·f) / (c − b²) ,    yükseklik = 100·s   [cm]"),
    ("p", "Son altı karedeki konumların ortalaması alınarak titreşim azaltılır. Ekranda son köşeden nişangaha sarı bir "
          "kılavuz çizgi, yükseklik adımında mavi dikey çizgi ve sonunda eşyanın yeşil tel çerçevesi çizilir; "
          "kullanıcı çerçevenin eşyaya oturup oturmadığını gözle denetler. Geometri işlevleri arayüzden ayrıdır "
          "ve elle hesaplanmış örneklerle test edilmiştir. Cihazda RealityKit'in zemin gölgesi hesaplamasında "
          "görülen bir Metal hatası, gölgeler kapatılarak giderilmiştir."),
    ("h3", "5.3.2 A4 kâğıdıyla fotoğraftan ölçüm"),
    ("p", "Düzlemdeki bir nokta (x, y) ile fotoğraftaki görüntüsü (u, v) arasında 3 × 3 bir homografi H vardır:"),
    ("formul", "[u  v  w]ᵀ = H · [x  y  1]ᵀ ,    (u/w, v/w) = görüntüdeki nokta"),
    ("p", "h₃₃ = 1 alınınca sekiz bilinmeyen kalır; A4 kâğıdının (210 × 297 mm) dört köşesi sekiz denklem verir. "
          "Doğrusal sistem, noktalar Hartley yöntemiyle normalleştirildikten sonra (ağırlık merkezi sıfıra, "
          "ortalama uzaklık √2'ye) kısmi pivotlu Gauss-Jordan yöntemiyle çözülür (Hartley ve Zisserman, 2004). "
          "Kâğıtla aynı düzlemdeki kutu yüzünün köşeleri H⁻¹ ile milimetreye çevrilir. Üst yüz en ve boyu, ön yüz "
          "yüksekliği verir. Benzetimde, kâğıdın hangi kenarının uzun kenar olduğunun yalnız görüntüdeki "
          "uzunluklardan çıkarılmasının 60°'lik bakış açılarında yanlış sonuç verdiği görülmüş; kâğıdın yönü, "
          "fotoğrafın EXIF odak uzaklığıyla hesaplanan gerçek en/boy oranından bulunacak biçimde düzeltilmiştir."),
    ("h3", "5.3.3 Yerleştirme probleminin modeli"),
    ("p", "Bagaj B = [0, W] × [0, D] × [0, H] ve engel kutuları O verilsin. Her eşya i için boyutlar (wᵢ, dᵢ, hᵢ), "
          "ağırlık mᵢ ve kural özellikleri bilinir. Bir plan, yerleşen eşyaların konum ve yönleri ile yükleme "
          "sırasıdır. Bir konumun geçerli olması için şu kuralların hepsi sağlanmalıdır:"),
    ("ol", [
        "**Sınır:** Eşya bagajın içinde kalır.",
        "**Çakışma yok:** Eşya, başka bir eşya ya da engelle iç hacim paylaşmaz.",
        "**Destek:** Eşya tabandadır ya da taban alanının en az %70'i altındaki yüzeylere oturur.",
        "**Kırılgan:** Kırılgan eşyanın üstüne eşya konmaz; kullanıcı \"hafif eşya konabilir\" dediyse yalnız en "
        "fazla 3 kg'lık (ağırlığı bilinmiyorsa yumuşak ya da 15 litreden küçük) eşya konabilir. Kırılgan eşyanın "
        "tabanının en az %90'ı sert bir yüzeye oturur.",
        "**Ağır alta:** Üstteki eşya alttakinden en fazla 5 kg ağır olabilir.",
        "**Yumuşak:** Yumuşak eşyanın (çanta) üstüne sert eşya konmaz.",
        "**Yükleme sırası:** Eşya bagaj ağzından düz itilerek yerine ulaşabilir; daha önce konmuş hiçbir eşya "
        "önünü kapatmaz.",
        "**Dik durma ve erişim:** Dik durması gereken eşyanın yüksekliği değişmez; \"kapağa yakın\" eşyanın önüne ve "
        "üstüne eşya konmaz.",
    ]),
    ("p", "Kullanıcı bir eşyayı yönlendirdiğinde (ör. \"daha öne\", \"bu konuma koyma\") eşyaya bir bölge ya da "
          "kaçınılacak kutular eklenir; kaçınılan kutuyla örtüşme en fazla %30 olabilir. Kurallar hem yeni "
          "eşyanın üstüne oturduğu eşyalar hem de altına kaydırıldığı eşyalar için (ters yönde) denetlenir."),
    ("p", "**Amaç fonksiyonu.** Planlar sözlük sırasıyla karşılaştırılan dört bileşenli bir vektörle "
          "değerlendirilir:"),
    ("formul", "f = ( V_öncelikli ,  V_sert ,  V_şekil alabilen ,  doğallık )"),
    ("p", "Önce kullanıcının \"mutlaka bagaja\" dediği eşyaların hacmi, sonra sert eşyaların, sonra şekil "
          "alabilen eşyaların (poşet, yorgan) hacmi en büyüklenir; böylece şekil alabilen bir eşya hiçbir zaman "
          "sert bir eşyanın yerini almaz. Aynı hacmi sığdıran planlar arasından en doğal olanı seçilir. Doğallık "
          "(0-1), üç oranın ortalamasıdır:"),
    ("formul", "yatıklık = Σ vᵢ·(taban alanıᵢ / en büyük yüzᵢ) / Σ vᵢ ,   alçaklık = 1 − z̄_ağırlıklı / H ,   sağlamlık = Σ vᵢ·desteklenen oranᵢ / Σ vᵢ"),
    ("p", "Tavlamadaki fark hesabı için vektör tek sayıya indirgenir: g = 2·V_öncelikli + V_sert + 0,5·V_şekil "
          "alabilen + 0,005·doğallık (hacimler toplam eşya hacmine bölünmüş olarak). Hacmin her %1'i doğallığın "
          "tamamından değerlidir."),
    ("h3", "5.3.4 Kod çözücüler ve benzetimli tavlama"),
    ("p", "Kod çözücü, eşya sırasını ve tercih edilen yönleri bir plana dönüştürür. **Uç nokta kod çözücüsü** "
          "(Crainic vd., 2008), (x, y, z) konumuna (dx, dy, dz) boyutlu bir kutu konunca (x+dx, y, z), (x, y+dy, z) "
          "ve (x, y, z+dz) adaylarını üretir ve her adayı diğer iki eksende ilk çarptığı yüzeye kadar izdüşürür. "
          "**EMS kod çözücüsü** boş hacmi maksimal boş kutular olarak tutar; yeni bir kutu bir boş kutuyla "
          "kesişince boş kutu silinir ve yerine kalan en fazla altı parça eklenir (Lai ve Chan, 1997). Bir eşyanın "
          "geometrik olarak konabilmesi için bir EMS'ye sığması gerekli ve yeterlidir. Her iki kod çözücüde aday "
          "konumlardan kurallara uyanlar arasında puanı en küçük olan seçilir: (z, y, x) \"önce alçak, sonra arka\"; "
          "(y, z, x) \"önce arka duvar\". Kırılgan ve yumuşak eşyalar için puanın başına tavana kalan mesafe eklenir; "
          "üstlerine zaten eşya konamayacağı için tavana yakın konmaları boşluğu azaltır."),
    ("p", "Kod çözücüler deterministiktir; planı belirleyen genler eşya sırası, her eşyanın tercih edilen yönü ve "
          "kod çözücünün kendisidir. Benzetimli tavlama (Kirkpatrick vd., 1983) her adımda rastgele bir komşuluk "
          "uygular (iki eşyanın yerini değiştir, bir eşyayı başka sıraya taşı, bir eşyanın yönünü değiştir, kod "
          "çözücüyü değiştir) ve yeni planı Metropolis kuralıyla kabul eder:"),
    ("formul", "Δ = g(yeni) − g(mevcut) ;   Δ ≥ 0 ise kabul, değilse e^(Δ/T) olasılıkla kabul ;   T(t) = T₀·(T₁/T₀)^(t/süre)"),
    ("p", "T₀ = 0,01 ve T₁ = T₀/60 alınmıştır (yoğun örneklerde 0,01-0,2 aralığı denenmiş, en iyisi 0,01 "
          "çıkmıştır). Başlangıç sırası: öncelikliler önce, kırılganlar sona, sonra ağırdan hafife ve büyükten "
          "küçüğe. Kuralların her çözümde uygulanması sayesinde arama yalnız geçerli planlar arasında dolaşır."),
    ("h3", "5.3.5 Paralel portföy, kurallı CP-SAT ve dalışlar"),
    ("p", "Hepsinin kurallara uyarak sığdığı bilinen çok dolu örneklerde her yöntemin çözebildiği örneklerin farklı "
          "olduğu görülmüştür. Bu nedenle servis birbirini tamamlayan yöntemleri ayrı işlemci çekirdeklerinde aynı "
          "süre sınırıyla (2 s) çalıştırır ve amaç fonksiyonuna göre en iyi planı seçer:"),
    ("ul", [
        "EMS + benzetimli tavlama (iki farklı tohumla),",
        "uç nokta + benzetimli tavlama,",
        "**kurallı CP-SAT:** Her eşya çifti için altı ayrım değişkeni (solunda, sağında, arkasında, önünde, altında, "
        "üstünde) tanımlanır; kırılgan, yumuşak ve ağır alta kuralları bu değişkenlerle yazılır; destek, her "
        "eşyanın tabanda olması ya da tek bir eşyanın üstüne en az %70 örtüşmeyle oturması olarak "
        "doğrusallaştırılır. Amaç yerleşen hacmi en büyüklemektir. Yükleme sırası çözümden topolojik sıralamayla "
        "çıkarılır; plan bağımsız kural denetiminden geçmezse CP-SAT'ın sırası ve yönleri kod çözücülere başlangıç "
        "olarak verilir,",
        "**rastgeleleştirilmiş açgözlü dalışlar (GRASP):** Önce boşluk seçilir (en alçak, en arka köşe), sonra o "
        "boşluğu en iyi dolduran eşya ve yön, temas oranına (duvar, taban ve diğer eşyalara değen yüzey / eşyanın "
        "toplam yüzeyi) göre seçilir (Burke vd., 2004; Feo ve Resende, 1995).",
    ]),
    ("p", "Tüm eşyalar sığdığında kalan süre en fazla 0,5 saniye doğallığı artırmaya harcanır. Servis, çekirdek "
          "sayısının bir eksiği kadar işçi süreci açar ve süreçleri açılışta başlatır; böylece ilk istek beklemez."),
    ("h3", "5.3.6 Yumuşak ve şekil alabilen eşyalar"),
    ("p", "Gerçek yüklemede çantalar ve poşetler bastırılarak boşluklara sokulur. Kırılgan olmayan yumuşak bir "
          "eşyanın yüksekliğinin en fazla %20 ezilebileceği kabul edilmiştir; sıkıştırılmış yön yalnız gerektiğinde "
          "seçilir ve planda \"biraz bastırarak yerleştirin\" yazar. Poşet, yorgan, mont gibi şekil alabilen eşyalar "
          "için hacmi koruyan farklı kutu biçimleri (en/boy oranı 0,55-1,7 katı) denenir. Amaç fonksiyonunda bu "
          "eşyaların hacmi sert eşyalardan sonra geldiği için önce sert eşyalar yerleşir, şekil alabilen eşyalar "
          "kalan boşluklara konur. Bir denetimde poşetle birlikte 345,7 L, poşetsiz 341,8 L sert eşya yerleşmiş; "
          "poşetin sert eşyaların yerini almadığı görülmüştür."),
    ("h3", "5.3.7 Öneriler, alternatif yerleşimler ve yönlendirme"),
    ("p", "**Öneri motoru (H6):** Sığmayan her eşya için önce kabin yeri aranır: en fazla 5 kg'lık eşya arka ayak "
          "boşluğuna (35 × 25 × 30 cm), ön yolcu ayak boşluğuna (40 × 40 × 35 cm) ya da emniyet kemeriyle arka "
          "koltuğa sığıyorsa önerilir. Sonra takas denenir: kabine konabilecek hafif bir eşya bagajdan alınırsa "
          "sığmayan eşyanın ve geri kalanların hepsinin sığıp sığmadığı denetlenir. Eşya kabine de konamıyorsa "
          "bir ya da iki eşyalık çıkarma seçenekleri küçük hacimden büyüğe denenir. \"Mutlaka bagaja\" denen "
          "eşyalar ve sığmayan eşyadan çok büyük olanlar çıkarılmak üzere önerilmez. Öneri süresi, plan "
          "süresinin bıraktığı kadarla (en fazla 0,8 s) sınırlıdır."),
    ("p", "**Alternatif yerleşimler:** Kullanıcı \"Başka yerleşim göster\" dediğinde portföyün diğer sonuçları, "
          "farklı tohumlardan kısa aramalar ve kod çözücülerin farklı kipleri aday havuzunu oluşturur. En iyi plana "
          "hacimce yakın (≥ %95) adaylardan, en iyi plandan ve birbirinden görünür biçimde farklı olanlar seçilir: "
          "en az bir eşyanın merkezi 10 cm'den fazla yer değiştirmelidir ve ayna görüntüsü planlar aynı sayılır. "
          "Seçilenler \"Daha dengeli\", \"Öncelikliler önde\", \"Daha az üst üste\" ya da \"Farklı yerleşim\" "
          "olarak etiketlenir."),
    ("p", "**Yönlendirme ve onarım:** Kullanıcı bir eşyayı yönlendirdiğinde önceki plan da servise gönderilir. "
          "Önce önceki planın eşyaları aynı sırayla korunup yeniden denetlenir, yalnız yönlendirilen eşya yeniden "
          "yerleştirilir; aday planlar arasından önceki plana en çok benzeyen seçilir. Böylece kullanıcının "
          "dokunmadığı eşyalar mümkün olduğunca yerinde kalır. Yönlendirilen eşya öncelikli sayılır; amaç onu "
          "taşımaktır, yerine başka bir eşya sığdırmak değil. Dışarıda kalan bir eşya için \"Bu bagajda olmalı\" "
          "dendiğinde eşya öncelikli yapılır ve uygulama yerine hangi eşyaların dışarıda kaldığını yazar."),
    ("h3", "5.3.8 Araç veritabanı, kendi bagajını ölçme ve topluluk doğrulaması"),
    ("p", "Veritabanında 29 araç modeli vardır (12 SUV, 7 hatchback, 6 sedan, 4 station); kaynaklar üretici "
          "teknik belgeleri, broşürleri ve kullanım kılavuzlarıdır. Davlumbazların konumu kaynaklarda "
          "bulunmadığından, en dar genişlik verildiyse tüm tabana uygulanır (güvenli taraf). Kullanıcı kendi "
          "bagajını aynı AR yöntemiyle beş noktadan (sol ve sağ davlumbaz iç yüzü, koltuk dibi, taban ucu, raf altı), "
          "isterse en geniş yer için iki nokta daha ekleyerek ölçer."),
    ("p", "Paylaşılan ölçüler yanlış olabileceği için iki aşamalı doğrulama yapılır. Otomatik denetimde ölçüler kasa "
          "tipine göre makul aralıkta olmalı ve bir dayanağı (kamera ölçümü ya da üretici hacmi) bulunmalıdır; "
          "üretici hacminin ölçülerden hesaplanan kutu hacmine oranı 0,6-2,2 dışında kalırsa ya da veritabanındaki "
          "aynı modelden %15'ten fazla farklıysa kullanıcı uyarılır. Topluluk denetiminde kayıt \"doğrulanmadı\" "
          "başlar; başka bir cihazdan onay alınca \"doğrulandı\" olur, üç şikâyet alan kayıt listeden gizlenir."),
    ("h3", "5.3.9 3B gösterim ve yükleme modu"),
    ("p", "Plan SceneKit ile gösterilir: bagaj tabanı, yan duvarlar, davlumbazlar, eğik arka koltuk sırtlığı ve "
          "kasa tipine göre bagaj üstü çizilir. Eşyalar bagaj ağzından kayarak yerine girer; bir adım geri "
          "gidildiğinde eşya geri çıkar. Bavullarda tekerlek ve tutamak, spor çantasında boyuna tutma kolları "
          "eşyanın kutusu içinde modellenmiştir. Yükleme modu her adımı tam ekranda gösterir ve "
          "AVSpeechSynthesizer ile Türkçe okur."),

    # ------------------------------------------------------------------ 6
    ("h1", "6. TEST"),
    ("h2", "6.1 Test Stratejisi ve Ortamı"),
    ("p", "Test dört düzeyde yapılmıştır:"),
    ("ol", [
        "**Birim testleri:** 94 Python testi (39 alt testle) ve 34 iOS testi. Geometri, homografi, kural "
        "denetimi, kod çözücüler, öneriler, alternatifler, onarım, şekil alabilen eşyalar, araç veritabanı ve "
        "topluluk doğrulaması test edilir.",
        "**Bağımsız kural denetimi:** Her deneyde dönen planlar, yerleştirme kodunu hiç çağırmayan quality.py ile "
        "yeniden denetlenir; ihlal sayısı raporlanır.",
        "**Deneyler:** H2 ve H3 rastgele örneklerle; gerçekçi senaryolar ve çok dolu bagaj deneyleri gerçek araç "
        "ölçüleriyle; A4 ölçümü Monte Carlo benzetimiyle. Tüm deneyler sabit tohumla tekrarlanabilir ve betikleri "
        "depodaki experiments klasöründedir.",
        "**Cihaz ve kullanıcı testleri:** Uygulama iOS simülatöründe ve iPhone 13'te denenmiş; 36 otomatik iOS "
        "testinin (34 birim, 2 arayüz) hepsi telefonda geçmiştir. H1 ve A4 gerçek eşyalarla ölçülmüştür; "
        "H4 gerçek boyutlu düzenekte yapılmıştır.",
    ]),
    ("p", "Algoritma deneyleri 4 çekirdekli bir Linux bilgisayarda, servisin uygulamadaki ayarıyla (3 işçi süreç, "
          "süre sınırı 2 s) çalıştırılmıştır. Servisin kullanıldığı MacBook Air'de 8 çekirdek vardır; bu nedenle "
          "raporlanan süreler gerçek kullanıma göre kötümser tarafta kalır."),
    ("h2", "6.2 Test Senaryoları ve Sonuçları"),
    ("tablo", 12, "Hedeflere Göre Test Senaryoları ve Sonuçları",
     ["Kod", "Senaryo", "Beklenen", "Sonuç"],
     [["T-H1", "11 eşya × 3 kamera ölçümü, şerit metreyle karşılaştırma", "Ortalama mutlak hata < 3 cm", "0,64 cm (90 ölçüm) - sağlandı"],
      ["T-H2", "60 rastgele örnek, 5/10/15 eşya, iki bagaj, uçtan uca servis işlevi", "En kötü süre < 3 s", "En kötü 2,62 s - sağlandı"],
      ["T-H3", "60 küçük örnek (4-8 eşya), CP-SAT kesin çözümüyle", "Ortalama fark < 10 puan", "Geometri 0,00; kurallı 4,18 puan - sağlandı"],
      ["T-H4", "5 senaryo, Duster düzeneği, elle ve planla", "En az 4 senaryoda plan: ≤ deneme, ≥ eşya, ihlal yok", "[[Tablo 20]]"],
      ["T-H5", "Veritabanı ve kendi bagajını ölçme", "≥ 20 model; ölçüm akışı", "29 model - sağlandı; [[araç ölçümü]]"],
      ["T-H6", "Sığmayan eşyalı planlar", "Her sığmayana öneri", "Sağlandı (öneri testleri, senaryolar)"],
      ["T-SEN", "10 gerçekçi senaryo, gerçek bagajlar", "Üst sınır kadar eşya, ihlal yok", "10/10, 0 ihlal"],
      ["T-A4", "Monte Carlo, 0-70°, σ = 2-10 piksel; 4 gerçek eşya", "Hata < 3 cm", "Benzetim ≤ 0,69 cm; gerçek 0,89 cm - sağlandı"]],
     [1.5, 5.8, 3.8, 4.9], None),
    ("h3", "6.2.1 H1: Artırılmış gerçeklikle ölçüm doğruluğu"),
    ("p", "Deneyde en uzun kenarı 20-80 cm aralığında olan 10 eşya ile aralığın dışında kalan bir büyük koli "
          "(84 cm) kullanılmıştır: kutular, koliler, üç bavul ve bir sırt çantası. Her eşya önce şerit metreyle "
          "ölçülmüş, sonra telefonla (iPhone 13, LiDAR'sız) 3 kez ölçülmüştür; her ölçüm en, boy ve yükseklik verir. "
          "Hata, her kenar için |ölçülen − gerçek| olarak hesaplanır. Ölçümler iyi ışıkta; desenli zeminde (63), az "
          "desenli parkede (18) ve düz zeminde (9) yapılmıştır. Öncü ölçümde bir MacBook Air'in genişliği 30,41 cm "
          "iken 30,5 cm ölçülmüştür."),
    ("tablo", 13, "H1: Eşyalara Göre Telefonla Ölçüm Hatası",
     ["Eşya", "Gerçek ölçü (cm)", "Ölçüm", "Ort. mutlak hata (cm)", "En büyük (cm)"],
     [["Ayakkabı kutusu", "32,6 × 22,3 × 12,3", "9", "0,54", "0,9"],
      ["Kargo kutusu", "28,6 × 21,1 × 10,8", "9", "0,58", "1,3"],
      ["Koli", "41,9 × 41,2 × 18,0", "9", "0,62", "1,5"],
      ["Kabin bavulu", "54,0 × 35,0 × 23,5", "9", "1,03", "2,2"],
      ["Orta bavul", "65,0 × 45,0 × 27,0", "9", "0,91", "2,2"],
      ["Büyük bavul", "75,0 × 50,0 × 30,0", "9", "0,56", "2,1"],
      ["Yassı kutu", "53,1 × 22,4 × 6,2", "9", "0,58", "1,2"],
      ["Yassı kutu 2", "50,0 × 31,3 × 6,6", "9", "0,52", "1,8"],
      ["Sırt çantası", "40,0 × 30,0 × 10,0", "9", "0,54", "1,4"],
      ["Küçük kutu", "35,0 × 19,7 × 12,4", "9", "0,52", "0,9"],
      ["**Toplam (20-80 cm)**", "", "**90**", "**0,64**", "**2,2**"],
      ["Büyük koli (aralık dışı)", "84,0 × 70,5 × 38,0", "9", "0,93", "3,3"]],
     [4.2, 4.4, 1.8, 3.2, 2.4],
     "Ham veri: experiments/H1/h1_olcumler.csv. Standart sapma 0,51 cm; ölçümlerin %81'inde hata ≤ 1 cm."),
    ("p", "Aralık içindeki 90 kenar ölçümünde ortalama mutlak hata 0,64 cm, en büyük hata 2,2 cm'dir; H1 hedefi "
          "(< 3 cm) sağlanmıştır (Tablo 13, Şekil 2). Kenarlara göre ortalama hata en 0,57, boy 0,63 ve yükseklik "
          "0,72 cm'dir: yükseklik, zeminden yükselen dikey doğru üzerinde işaretlendiği için biraz daha belirsizdir. "
          "Bavullarda hata görece yüksektir (kabin 1,03, orta 0,91 cm), çünkü kubbeli gövde, tekerlek ve saplar "
          "nedeniyle köşenin yeri kesin değildir. Aralık dışındaki büyük kolide ortalama 0,93 cm, en büyük 3,3 cm "
          "bulunmuştur. Zemin desenine göre fark küçüktür (desenli 0,62, parke 0,73, düz 0,62 cm)."),
    ("sekil", 2, "H1: Eşyalara Göre Ortalama ve En Büyük Ölçüm Hatası", "fig/h1_hata.png", 14.5,
     "* Büyük koli en uzun kenarı 80 cm'yi aştığı için H1 aralığının dışındadır."),
    ("p", "Deney sırasında iki sorun bulunup düzeltilmiştir. Büyük kutularda telefon bazen kutunun üst yüzünü zemin "
          "sanıyor ve yüksekliği yarı değerinde ölçüyordu; zemin artık ARKit'in zemin sınıfından ya da kameranın "
          "altındaki en alçak yatay düzlemden seçilmektedir. Düz beyaz zeminde ise LiDAR'sız telefon yüzeyi "
          "izleyemediği için ölçüm anlamsızdır; uygulama bu durumu yakalayıp altına gazete ya da desenli bir örtü "
          "konmasını önerir. Bu bir donanım sınırlılığıdır (Bölüm 7.2)."),
    ("h3", "6.2.2 A4 kâğıdıyla fotoğraftan ölçüm"),
    ("p", "Yöntemin hata davranışı önce Monte Carlo benzetimiyle incelenmiştir: 4032 × 3024 piksellik ve 69° yatay "
          "görüş açılı bir kamera, yüzün görüntünün yaklaşık %70'ini kapladığı çekimler ve köşe işaretleme hatası "
          "N(0, σ) piksel. Her hücrede 400 deneme yapılmıştır (Tablo 14)."),
    ("tablo", 14, "A4 Ölçümü Benzetimi: Ortalama Mutlak Hata (cm)",
     ["Yüz (cm)", "Bakış açısı", "σ = 2 px", "σ = 5 px", "σ = 10 px"],
     [["30 × 20", "0°", "0,03", "0,06", "0,13"], ["30 × 20", "60°", "0,04", "0,11", "0,23"],
      ["50 × 40", "0°", "0,06", "0,14", "0,31"], ["50 × 40", "60°", "0,10", "0,25", "0,52"],
      ["80 × 50", "0°", "0,14", "0,34", "0,71"], ["80 × 50", "60°", "0,19", "0,52", "1,15"],
      ["80 × 50", "70°", "0,24", "0,69", "1,87"]],
     [3.0, 3.0, 3.3, 3.3, 3.4],
     "Tüm açılar (0°, 20°, 40°, 60°, 70°) depodaki experiments/A4 klasöründedir. Hata, yüz büyüdükçe ve bakış "
     "açısı arttıkça büyür; σ = 5 piksellik işaretleme hatasında en kötü durum 0,69 cm'dir."),
    ("p", "Gerçek fotoğraflarla, telefonla ölçülmesi en zor olan dört büyük eşya (üç bavul ve büyük koli) A4 kâğıdı "
          "yanlarına konarak ölçülmüştür. 12 kenar ölçümünde ortalama mutlak hata 0,89 cm (standart sapma 0,46), en "
          "büyük hata 1,5 cm'dir: kabin bavulu 1,30, orta bavul 0,97, büyük bavul 0,63 ve büyük koli 0,67 cm. Telefonla "
          "ölçümün aralığı dışındaki büyük koli de A4 yöntemiyle 3 cm sınırının rahatça altında ölçülmüştür."),
    ("h3", "6.2.3 H3: Kesin çözüme uzaklık"),
    ("p", "Küçük örneklerde (4-8 eşya) uygulamanın algoritması, CP-SAT'ın 60 saniyede bulduğu kesin çözümle "
          "karşılaştırılmıştır. Kesin model yalnız geometriyi içerir (sınır ve çakışma); bu nedenle kurallı plan "
          "için değeri bir üst sınırdır. İki örnek seti kullanılmıştır: herkesin sığdığı geniş bagaj (100 × 90 × 50 "
          "cm) ve eşya hacminin bagaj hacmine oranının ortalama 0,98 olduğu küçük bagaj (80 × 60 × 45 cm). Kesin "
          "çözücü 60 örneğin hepsinde en iyiliği kanıtlamıştır (Tablo 15)."),
    ("tablo", 15, "H3: Kesin Çözüme Göre Hacim Kullanımı (%)",
     ["Bagaj", "n", "Doluluk", "Kesin (geometri)", "Arca (geometri)", "Arca (tüm kurallar)", "Fark, kurallı (puan)"],
     [["Geniş", "4", "0,36", "36,4", "36,4", "36,4", "0,00"], ["Geniş", "6", "0,48", "47,0", "47,0", "44,8", "2,12"],
      ["Geniş", "8", "0,54", "53,6", "53,6", "53,0", "0,59"], ["Küçük", "4", "0,76", "55,5", "55,5", "47,7", "7,78"],
      ["Küçük", "6", "1,01", "63,2", "63,2", "54,6", "8,57"], ["Küçük", "8", "1,12", "64,7", "64,7", "54,6", "10,11"],
      ["**Tümü**", "4-8", "-", "-", "fark 0,00", "-", "**4,18**"]],
     [1.9, 1.3, 1.9, 2.6, 2.6, 2.8, 2.9],
     "Her satır 6 örneğin ortalamasıdır (n = 5 ve 7 satırları depoda). Doluluk = toplam eşya hacmi / bagaj hacmi; "
     "1'den büyükse eşyaların hepsi sığamaz. Fark = kesin − Arca."),
    ("p", "Yalnız geometri kurallarıyla Arca 60 örneğin 60'ında kesin optimumu bulmuştur (fark 0,00 puan). Tüm "
          "kurallarla ortalama fark 4,18 puandır ve H3 ölçütü (< 10) sağlanmıştır. Küçük bagajdaki kurallı farkın "
          "büyük kısmı algoritmadan değil kurallardan gelir: ağır eşyanın hafifin üstüne, sert eşyanın kırılganın "
          "üstüne konmasını gerektiren yerleşimler kesin modelde serbesttir. Ara raporda tek yöntemle (uç nokta + "
          "tavlama, 1 s) bu fark geometride 1,33 puandı; paralel portföyle sıfıra inmiştir."),
    ("h3", "6.2.4 Gerçekçi senaryolar"),
    ("p", "Gerçek eşya boyutları ve veritabanındaki gerçek bagajlarla 10 senaryo kurulmuştur (Tablo 16). Kesin "
          "çözücü yalnız geometriyle sığabilecek eşya sayısının üst sınırını verir."),
    ("tablo", 16, "Gerçekçi Senaryolarda Sonuçlar",
     ["Senaryo", "Araç (bagaj, cm)", "Doluluk", "Yerleşen", "Üst sınır", "İhlal", "Süre (s)"],
     [["Hafta sonu kaçamağı", "Renault Clio IV (101×65×56)", "0,34", "4/4", "4/4", "0", "0,51"],
      ["Haftalık market", "Renault Clio IV (101×65×56)", "0,46", "7/7", "7/7", "0", "0,50"],
      ["Aile tatili (4 kişi)", "Volvo XC60 (112×96×78)", "0,49", "7/7", "7/7", "0", "0,50"],
      ["Tatil, kompakt SUV", "Dacia Duster 3 (100×66×71)", "0,64", "5/5", "5/5", "0", "0,57"],
      ["Bebekli gezi", "Volvo V60 (106×103×64)", "0,50", "5/5", "5/5", "0", "0,50"],
      ["İş seyahati, sedan", "Renault Talisman (114×120×42)", "0,46", "5/5", "5/5", "0", "0,50"],
      ["Taşınma kolileri", "Dacia Sandero 3 (103×82×60)", "0,43", "6/6", "6/6", "0", "0,50"],
      ["Kırılganlar ve market", "Dacia Duster 3 (100×66×71)", "0,40", "6/6", "6/6", "0", "0,50"],
      ["Elektrikli fastback", "Polestar 2 (100×102×45)", "0,42", "4/4", "4/4", "0", "0,50"],
      ["Küçük hatchback, çok eşya", "Renault Clio IV (101×65×56)", "0,74", "5/5", "5/5", "0", "0,55"]],
     [4.0, 4.6, 1.5, 1.6, 1.6, 1.1, 1.6],
     "Süre, tüm eşyalar sığınca doğallaştırmaya ayrılan 0,5 s'yi içerir. Ara raporda son senaryoda 4/5 eşya "
     "yerleşiyordu; portföyle 5/5 yerleşmektedir."),
    ("h3", "6.2.5 Çok dolu bagajlar"),
    ("p", "Gerçek kullanımda asıl zor durum bagajın neredeyse dolu olduğu durumdur. Hepsinin kurallara uyarak "
          "sığdığı bilinen örnekler üretilmiş (4 bagaj × 5 örnek, eşya hacmi bagajın %80, %90 ve %100'ü, 8-16 "
          "eşya) ve yöntemler 2 saniyelik süreyle karşılaştırılmıştır (Tablo 17)."),
    ("tablo", 17, "Çok Dolu Örneklerde Tüm Eşyaların Yerleştiği Örneklerin Oranı",
     ["Yöntem", "Tüm eşyaların yerleştiği örnekler", "Yerleşen hacim oranı"],
     [["Uç nokta + tavlama (ara rapordaki yöntem)", "%47", "%92,5"],
      ["EMS + tavlama", "%49", "%93,8"],
      ["Portföy, 2 çekirdek", "%54", "%94,7"],
      ["Portföy, 4 çekirdek", "%62", "%96,1"]],
     [7.0, 5.0, 4.0],
     "180 örnek; kural ihlali her yöntemde 0. Eşya sayısı arttıkça (16 eşya, %90-100) hiçbir yöntem örneklerin "
     "çoğunu tamamen çözememektedir."),
    ("p", "Ayrıca gerçek eşya kataloğuyla (bavul, koli, çanta, poşet, yorgan) dört araçta eşya hacmi bagajın %75-90'ı "
          "olan örnekler denenmiştir. Bu örneklerin bir kısmında tüm eşyalar geometrik olarak sığsa bile kurallara "
          "uyarak sığmamaktadır. Kuralları içeren CP-SAT modeline 20 s verilip uygulamanın 2 s'lik sonucuyla "
          "karşılaştırıldığında, geometrik olarak çözülebilen 23 örneğin 21'inde aynı sonuç, 1'inde uygulamanın "
          "daha iyi sonucu, 1'inde bir eşya eksik sonuç alınmıştır."),
    ("h3", "6.2.6 H4: Planla yükleme ve elle yükleme"),
    ("p", "Araç erişimi olmadığı için Dacia Duster (3. nesil) bagajının gerçek boyutlu bir düzeneği kurulmuştur: yerde "
          "100 × 66,5 cm'lik bir alan ve 70,6 cm yükseklik sınırı. Eşyalar H1'de şerit metreyle ölçülen 11 eşyadır. "
          "Beş senaryo kurulmuştur (Tablo 18): doluluk yaklaşık %70, %80, %85, %90 ve kırılgan ve ağır eşyalı %90. "
          "Her senaryo iki kez yüklenmiştir: planı görmeden elle ve uygulamanın planıyla (yükleme modu izlenerek). "
          "Öğrenme etkisini dengelemek için ilk yöntem senaryodan senaryoya değiştirilmiştir. Öneri formundaki "
          "tanıma uygun olarak her turda sığan eşya sayısı, deneme sayısı (eşyanın bagaja her konuşu 1; yer "
          "değiştirme, çevirme ya da çıkarıp yeniden koyma +1) ve yerleştirme başarısı (senaryonun tüm eşyaları "
          "kurallara uygun sığdı mı) kaydedilmiş; ek olarak süre ve kural ihlalleri not edilmiştir. Ölçüt: en az 4 "
          "senaryoda plan, elle yüklemeden daha az ya da eşit denemeyle en az aynı sayıda eşya sığdırır ve hiç "
          "kural ihlali olmaz."),
    ("tablo", 18, "H4 Senaryoları ve Uygulamanın Planı",
     ["Senaryo", "Eşyalar", "Eşya hacmi / bagaj", "Planda sığan", "Sığmayan", "Plan süresi (s)", "Planın öngördüğü deneme"],
     [["S1", "Ayakkabı kutusu, küçük kargo, koli, kabin bavulu, büyük koli, yassı kutu ×2", "%71", "7 / 7", "—", "0,52", "7"],
      ["S2", "S1 − kabin bavulu + orta bavul, sırt çantası", "%81", "8 / 8", "—", "0,57", "8"],
      ["S3", "Ayakkabı kutusu, küçük kargo, koli, kabin ve orta bavul, büyük koli, yassı kutu", "%86", "6 / 7", "Koli", "1,00", "6"],
      ["S4", "S3 + yassı kutu 2, sırt çantası", "%90", "8 / 9", "Koli", "1,00", "8"],
      ["S5", "Ayakkabı kutusu, küçük kargo, koli*, büyük bavul**, büyük koli, yassı kutu ×2, sırt çantası, küçük kutu*", "%90", "7 / 9", "Koli, büyük bavul", "1,00", "7"]],
     [1.3, 6.2, 1.8, 1.6, 2.0, 1.6, 2.0],
     "* kırılgan, ** ağır. Plan, servisin uygulamadaki ayarıyla düzeneğin ölçülerine göre hesaplanmıştır; bağımsız "
     "kural denetiminde (quality.py) tüm planlarda ihlal sayısı 0'dır. Ağırlıklar tahminidir (bavullar 7, 12, 20 kg)."),
    ("sekil", 3, "H4: Uygulamanın Beş Senaryo İçin Planı", "fig/h4_planlar.png", 15.0,
     "Bagaj ağzından bakış; numaralar yükleme sırasıdır."),
    ("p", "Planın sığdıramadığı eşyaların kaçınılmaz olup olmadığı, kuralsız (yalnız geometri) CP-SAT modeliyle "
          "kontrol edilmiştir (Tablo 19). S3 ve S4'te çözücü, eşyaların tamamının hiçbir dizilimle sığmadığını "
          "kanıtlamış; uygulamanın planı bu en iyi sayıya ulaşmıştır. S5'te kurallar olmadan 8 eşya sığabilirken "
          "plan 7 eşya yerleştirmiştir: aradaki fark, kırılgan eşyaların üstünün boş kalması kuralının bedelidir. "
          "Sığmayan eşyalar için uygulama koliye arka koltuğu (emniyet kemeriyle) önermiş; ağır büyük bavul için "
          "kabin önerisi verilmemiş, tek bir eşyayı çıkararak yer açılamadığından genel uyarı gösterilmiştir. Birden "
          "çok eşyanın birlikte çıkarılmasını öneren bir seçenek gelecek çalışmalara bırakılmıştır."),
    ("tablo", 19, "H4: Planın Kesin Çözücünün Üst Sınırıyla Karşılaştırılması",
     ["Senaryo", "Plan (kurallı)", "En fazla (kuralsız, kanıtlı)", "Yorum"],
     [["S3", "6 / 7", "6 / 7", "En iyi sayı"], ["S4", "8 / 9", "8 / 9", "En iyi sayı"],
      ["S5", "7 / 9", "8 / 9", "Fark kırılganlık kuralından"]],
     [1.6, 2.6, 4.0, 5.0], "CP-SAT, 50 s; üç senaryoda da en iyilik kanıtlanmıştır (OPTIMAL)."),
    ("p", "Düzenekte elle ve planla yüklemenin ölçüm sonuçları Tablo 20'de verilmiştir."),
    ("tablo", 20, "H4: Elle ve Planla Yüklemenin Ölçüm Sonuçları",
     ["Senaryo", "Yöntem", "Sığan eşya", "Deneme sayısı", "Yerleştirme başarısı", "Süre (dk)", "İhlal"],
     [["S1", "Elle", "", "", "", "", ""], ["S1", "Arca", "", "", "", "", ""],
      ["S2", "Elle", "", "", "", "", ""], ["S2", "Arca", "", "", "", "", ""],
      ["S3", "Elle", "", "", "", "", ""], ["S3", "Arca", "", "", "", "", ""],
      ["S4", "Elle", "", "", "", "", ""], ["S4", "Arca", "", "", "", "", ""],
      ["S5", "Elle", "", "", "", "", ""], ["S5", "Arca", "", "", "", "", ""]],
     [1.6, 1.8, 2.2, 2.4, 3.2, 2.0, 1.6], None),
    ("p", "[[Tablo 20'nin yorumu ve ölçütün sağlanıp sağlanmadığı öğrenci tarafından eklenecektir.]]"),
    ("h3", "6.2.7 H5: Araç veritabanı ve kendi bagajını ölçme"),
    ("p", "Veritabanı 29 modelle hedefi (≥ 20) aşmıştır. Her kayıt üretici kaynağına bağlıdır; yüksekliği kaynakta "
          "olmayan beş model için yükseklik, aynı platformdaki araçlardan tahmin edilmiş ve kayıtta \"tahmin\" "
          "olarak işaretlenmiştir. [[Gerçek bir araçta kamerayla ve şerit metreyle bagaj ölçümü yapılabildiyse "
          "sonuç eklenecek; yapılamadıysa bu durum sınırlılık olarak yazılacak.]]"),
    ("h2", "6.3 Performans Değerlendirmesi"),
    ("p", "H2'de servisin plan işlevi uçtan uca ölçülmüştür: paralel portföy (2 s) ve sığmayan eşyalar varsa öneri "
          "üretimi; ağ gecikmesi hariçtir. Örnekler rastgele üretilmiştir (en 15-60, boy 15-50, yükseklik 10-40 "
          "cm; ağırlık 1-25 kg; %15 kırılgan, %20 dik durmalı). Sonuçlar Şekil 4 ve Tablo 21'dedir."),
    ("sekil", 4, "H2: Eşya Sayısına Göre Plan Üretme Süresi", "fig/h2_sure.png", 14.5,
     "Noktalar 10 örneğin ortalaması, çizgiler en küçük ve en büyük süredir. Kesik çizgi H2 sınırıdır (3 s)."),
    ("tablo", 21, "H2: Plan Üretme Süresi ve Hacim Kullanımı",
     ["Bagaj", "Eşya", "Ortalama süre (s)", "En kötü süre (s)", "Ort. yerleşen", "Hacim kullanımı (%)"],
     [["Geniş (100×90×50)", "5", "0,51", "0,55", "5,0 / 5", "40,0"], ["Geniş (100×90×50)", "10", "1,97", "2,62", "9,5 / 10", "63,9"],
      ["Geniş (100×90×50)", "15", "2,61", "2,62", "11,1 / 15", "75,7"], ["Küçük (80×60×45)", "5", "1,91", "2,15", "3,2 / 5", "53,5"],
      ["Küçük (80×60×45)", "10", "2,54", "2,62", "5,0 / 10", "65,7"], ["Küçük (80×60×45)", "15", "2,60", "2,61", "5,8 / 15", "72,7"]],
     [3.6, 1.4, 2.6, 2.6, 2.6, 3.2], None),
    ("p", "En kötü süre 2,62 saniyedir ve H2 (< 3 s) sağlanmıştır. Tüm eşyalar kolayca sığdığında plan yarım "
          "saniyede döner; sığmayan eşya olduğunda süre sınırının tamamı kullanılır. İlk ölçümde 15 eşyalı geniş "
          "bagajda en kötü süre 3,06 s çıkmış, öneri üretimi bütçesini aşıyordu. Öneri süresi planın bıraktığı "
          "süreyle sınırlanınca en kötü süre 2,62 s'ye inmiştir. Uçtan uca denemede simülatör-servis arasındaki "
          "ağ ve kodlama süresi yaklaşık 1,4 s ölçülmüştü; telefonda kullanıcıya planın gelmesi bu nedenle 3-4 "
          "saniyeyi bulabilir. iPhone 13'te ev Wi-Fi'ı üzerinden 11 eşyalık (bagajdan büyük) bir planda hesaplama "
          "2,0 s, kullanıcıya ulaşma toplam 3,1 s gözlenmiştir; aradaki fark ağ ve veri dönüşümüdür. Uygulama "
          "kullanıcıya yalnız hesaplama süresini gösterir. Ağ süresi, servis telefona taşınırsa ortadan kalkar "
          "(Bölüm 7.3)."),

    # ------------------------------------------------------------------ 7
    ("h1", "7. SONUÇ VE ÖNERİLER"),
    ("h2", "7.1 Sonuçlar"),
    ("p", "Proje kapsamında, eşyaları telefonla ölçüp araç bagajı için kurallı ve adım adım bir yükleme planı "
          "üreten çalışan bir sistem geliştirilmiştir. Hedeflerin durumu Tablo 22'de özetlenmiştir."),
    ("tablo", 22, "Hedeflerin Durumu",
     ["Hedef", "Ölçüt", "Sonuç", "Durum"],
     [["H1", "Ortalama mutlak hata < 3 cm", "0,64 cm (11 eşya, 90 ölçüm)", "Sağlandı"],
      ["H2", "15 eşyaya kadar plan < 3 s", "En kötü 2,62 s", "Sağlandı"],
      ["H3", "Kesin çözüme fark < 10 puan", "Geometri 0,00; kurallı 4,18 puan", "Sağlandı"],
      ["H4", "≥ 5 senaryoda elle karşılaştırma", "[[...]]", "[[...]]"],
      ["H5", "≥ 20 araç; kendi bagajını ölçme", "29 araç; ölçüm akışı uygulamada", "Sağlandı [[araç denemesi]]"],
      ["H6", "3B adım adım plan; öneriler", "Animasyonlu plan, kabin/takas/çıkarma önerileri, alternatifler", "Sağlandı"],
      ["Ek", "A4 referanslı ölçüm", "Benzetimde ≤ 0,69 cm; gerçek 4 eşyada 0,89 cm", "Sağlandı"]],
     [1.4, 4.6, 6.4, 3.6], None),
    ("p", "Algoritma tarafındaki temel bulgu, tek bir yöntemin her örnekte en iyi olmadığıdır: uç nokta, EMS, kurallı "
          "CP-SAT ve dalışlar farklı örneklerde başarılıdır. Bunları ayrı çekirdeklerde aynı anda çalıştırmak, süreyi "
          "artırmadan çözülen örnek oranını %47'den %62'ye çıkarmıştır. İkinci bulgu, çok dolu bagajda sığmayan "
          "eşyaların çoğunlukla algoritmadan değil kurallardan kaynaklandığıdır; bu durumda öneri kartları "
          "(kabin, takas, çıkarma) devreye girer."),
    ("h2", "7.2 Karşılaşılan Güçlükler"),
    ("ul", [
        "**LiDAR'sız ölçüm:** iPhone 13'te desensiz yüzeylerde yüzey geç bulunmuş ve köşeden köşeye zemin yüksekliği "
        "değişmiştir. Ölçüm dört kez yeniden tasarlanmıştır; son sürümde zemin ilk köşede sabitlenip sonraki "
        "köşeler ışın-düzlem kesişimiyle bulunur ve yükseklik dikey çizgiyle ölçülür.",
        "**Yerel optimum:** İlk yerel arama süre artırılsa da aynı sonuçta kalmıştır; arama uzayına yön ve kod "
        "çözücü eklenip benzetimli tavlamaya geçilmiş, ardından paralel portföy kurulmuştur.",
        "**Kesin modelin kapsamı:** Kesin model kuralları içermediğinden bir üst sınırdır; karşılaştırma bu "
        "nedenle hem yalnız geometriyle (birebir) hem de tüm kurallarla yapılmıştır.",
        "**\"Doğru\" ama doğal olmayan planlar:** İlk planlarda eşyalar dikine duruyor, laptop çantasının üstüne "
        "kırılgan kutu konuyordu. Doğallık ölçütü, yumuşak eşya kuralı ve kırılgan için sert zemin kuralı bu "
        "gözlemlerden eklenmiştir.",
        "**Bagaj verisi:** Üreticiler çoğunlukla yalnız litre verir; iç ölçüler kılavuzlardan toplanmış, eksik "
        "yükseklikler tahmin edilip işaretlenmiştir.",
        "**Araç erişimi:** H4 gerçek araç yerine gerçek boyutlu düzenekte yapılmıştır.",
        "**Düz zeminde ölçüm:** LiDAR'sız telefon desensiz beyaz zeminde yüzeyi izleyemez; ölçüm anlamsızlaşır. "
        "Uygulama bunu fark edip eşyanın altına gazete ya da desenli örtü konmasını önerir.",
        "**Ağırlıklar:** Deney eşyaları tartılmamıştır; uygulamadaki ağırlıklar tahminidir (bavullar dolu, "
        "koliler hafif varsayılmıştır) ve raporda ölçüm olarak sunulmamıştır.",
    ]),
    ("h2", "7.3 Gelecek Çalışmalar için Öneriler"),
    ("ul", [
        "**Otomatik eşya ölçümü:** LiDAR sensörlü telefonlarda derinlik verisinden eşyanın otomatik algılanıp "
        "ölçülmesi; kullanıcının köşe işaretleme adımı ortadan kalkar.",
        "**Gerçekçi bagaj geometrisi:** Eğik arka koltuk sırtlığı, sedan bagaj ağzının darlığı, eğimli bagaj kapağı "
        "ve taban altı bölmesinin modele eklenmesi.",
        "**Canlı AR yönlendirme:** Planın kamera görüntüsünde gerçek bagajın üstüne yerleştirilerek gösterilmesi.",
        "**Cihazda çalışma:** Algoritmanın telefona taşınarak servise ve ağa ihtiyaç kalmaması.",
        "**Yaygın eşya kataloğu:** Standart bavul ve koli ölçülerinden seçim yaparak ölçümün hızlanması.",
        "**Gerçek araçlarla geniş değerlendirme:** Farklı kasa tiplerinde ve daha çok kullanıcıyla H4 tekrarı.",
    ]),
]

KAYNAKCA = [
    "Apple Inc. (t.y.). *ARKit* [Geliştirici belgeleri]. https://developer.apple.com/documentation/arkit",
    "Barrow, G. (2025, 19 Mayıs). Load your van with a new mobile app. *Van Reviewer*. https://vanreviewer.co.uk/news/load-your-van-with-a-new-mobile-app/",
    "Bischoff, E. E., & Ratcliff, M. S. W. (1995). Issues in the development of approaches to container loading. *Omega, 23*(4), 377-390.",
    "Bortfeldt, A., & Wäscher, G. (2013). Constraints in container loading - A state-of-the-art review. *European Journal of Operational Research, 229*(1), 1-20. https://doi.org/10.1016/j.ejor.2012.12.006",
    "Burke, E. K., Kendall, G., & Whitwell, G. (2004). A new placement heuristic for the orthogonal stock-cutting problem. *Operations Research, 52*(4), 655-671.",
    "Crainic, T. G., Perboli, G., & Tadei, R. (2008). Extreme point-based heuristics for three-dimensional bin packing. *INFORMS Journal on Computing, 20*(3), 368-384. https://doi.org/10.1287/ijoc.1070.0250",
    "Eisenbrand, F., Funke, S., Karrenbauer, A., Reichel, J., & Schömer, E. (2005). Packing a trunk - now with a twist! In *Proceedings of the 2005 ACM Symposium on Solid and Physical Modeling (SPM '05)*. ACM.",
    "Feo, T. A., & Resende, M. G. C. (1995). Greedy randomized adaptive search procedures. *Journal of Global Optimization, 6*(2), 109-133.",
    "Gonçalves, J. F., & Resende, M. G. C. (2013). A biased random key genetic algorithm for 2D and 3D bin packing problems. *International Journal of Production Economics, 145*(2), 500-510.",
    "Google. (t.y.). *OR-Tools* [Yazılım]. https://developers.google.com/optimization",
    "Hartley, R., & Zisserman, A. (2004). *Multiple view geometry in computer vision* (2nd ed.). Cambridge University Press. https://doi.org/10.1017/CBO9780511811685",
    "Kirkpatrick, S., Gelatt, C. D., & Vecchi, M. P. (1983). Optimization by simulated annealing. *Science, 220*(4598), 671-680. https://doi.org/10.1126/science.220.4598.671",
    "Kumar, S. (2018). Guided best fit of luggage in the trunk. *Create the Future Design Contest, Tech Briefs*. https://contest.techbriefs.com/2018/entries/automotive-transportation/9040",
    "Lai, K. K., & Chan, J. W. M. (1997). Developing a simulated annealing algorithm for the cutting stock problem. *Computers & Industrial Engineering, 32*(1), 115-127.",
    "Martello, S., Pisinger, D., & Vigo, D. (2000). The three-dimensional bin packing problem. *Operations Research, 48*(2), 256-267. https://doi.org/10.1287/opre.48.2.256.12386",
    "Parreño, F., Alvarez-Valdes, R., Tamarit, J. M., & Oliveira, J. F. (2008). A maximal-space algorithm for the container loading problem. *INFORMS Journal on Computing, 20*(3), 412-422.",
    "Wäscher, G., Haußner, H., & Schumann, H. (2007). An improved typology of cutting and packing problems. *European Journal of Operational Research, 183*(3), 1109-1130.",
]

EKLER = [
    ("h2", "Ek A. Kaynak Kod Listeleri"),
    ("p", "Kaynak kodun tamamı, deney betikleri ve ham sonuçlar GitHub'daki özel depodadır; danışmana ve jüriye "
          "erişim verilebilir. [[Depo bağlantısı eklenecek.]] Deponun yapısı Tablo A1'dedir."),
    ("tablo", "A1", "Deponun Yapısı",
     ["Klasör", "İçerik"],
     [["Arca/Arca", "iOS uygulaması (Swift, 20 dosya) ve gömülü araç veritabanı (vehicles.sqlite)"],
      ["Arca/ArcaTests", "iOS birim testleri (34 test)"],
      ["server/arca", "Yerleştirme servisi (Python, 17 modül)"],
      ["server/tests", "Python birim testleri (94 test)"],
      ["data", "vehicles.csv (29 araç, kaynaklı), topluluk araçları"],
      ["experiments", "H1, A4, H2, H3, H4, H5, senaryolar, çok dolu örnekler: betikler, ham CSV'ler ve SONUC dosyaları"],
      ["docs", "Karar kaydı ve plan (PLAN.md), YZ kullanım günlüğü (YZ_GUNLUGU.md), ara rapor"]],
     [3.6, 12.4], None),
    ("h2", "Ek B. Kullanıcı Kılavuzu"),
    ("p", "**Kurulum.** Mac'te servis, depo kökündeki Arca Servisi Başlat.command dosyasıyla (ya da "
          "server/run_server.sh) başlatılır; servis yerel ağda 8000 portunu dinler. Uygulama Xcode ile iPhone'a "
          "yüklenir. Telefon ve Mac aynı Wi-Fi ağında olmalıdır; uygulamada Ayarlar → Sunucu adresi alanına "
          "http://<Mac-adı>.local:8000 yazılır ve Bağlantıyı test et'e basılır."),
    ("p", "**Kullanım.**"),
    ("ol", [
        "Araç kartına dokunup aracını seç; listede yoksa Aracımı ekle → Bagajı kamerayla ölç.",
        "+ → Kamerayla ölç: telefonu yavaşça gezdir, nişangah yeşil olunca eşyanın üç alt köşesini ve mavi çizgi "
        "boyunca üst köşesini işaretle; tel çerçeve eşyaya oturuyorsa Bu ölçüyü kullan.",
        "Formda eşyaya ad ver; ağırlık, kırılgan, dik dursun, yumuşak, şekil alabilir, kapağa yakın ve mutlaka "
        "bagaja seçeneklerini gir.",
        "Plan'a bas. Adımlar arasında ilerle ya da oynat; sığmayanlar için öneri kartlarına bak.",
        "Beğenmediysen Başka yerleşim göster; bir eşyayı seçip Yerini değiştir; dışarıda kalan eşya için Bu "
        "bagajda olmalı. Geri al önceki plana döner.",
        "Yükle'ye basıp yükleme modunda adımları sesli takip et.",
    ]),
    ("h2", "Ek C. Ek Test Çıktıları ve Ekran Görüntüleri"),
    ("p", "Tüm deneylerin ham sonuçları depodaki experiments klasöründe CSV ve Markdown olarak bulunmaktadır: "
          "H2 (h2_final_sonuclar.csv, 60 örnek), H3 (h3_final_sonuclar.csv, 60 örnek), A4 benzetimi "
          "(a4_sonuclar.csv), H1 ve A4 gerçek ölçümleri (h1_olcumler.csv; şerit metre, kamera ve A4 değerleri), "
          "gerçekçi senaryolar ve çok dolu örnekler. [[H4 verileri, fotoğrafları ve uygulama ekran görüntüleri "
          "eklenecek.]]"),
]
