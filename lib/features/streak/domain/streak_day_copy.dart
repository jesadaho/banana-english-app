class StreakDayCopy {
  const StreakDayCopy({
    required this.title,
    required this.message,
    this.titleEn,
    this.messageEn,
  });

  final String title;
  final String message;

  /// Spoken on milestone days. Device Thai TTS sounds robotic, so this is English.
  final String? titleEn;
  final String? messageEn;

  String titleFor({required bool english}) =>
      english ? (titleEn ?? title) : title;

  String messageFor({required bool english}) =>
      english ? (messageEn ?? message) : message;
}

StreakDayCopy streakDayCopyFor(int streakDays) {
  if (streakDays <= 0) return _byDay[1]!;
  return _byDay[streakDays] ?? _fallback101Plus;
}

const _fallback101Plus = StreakDayCopy(
  title: 'ต้นไม้แห่งเสียง',
  titleEn: 'The tree of voice',
  message: 'เสียงของคุณยังคงหล่อเลี้ยงต้นไม้ให้เติบโตต่อไป',
  messageEn: 'Your voice still nourishes the tree and helps it grow.',
);

const _byDay = <int, StreakDayCopy>{
  1: StreakDayCopy(
    title: 'เมล็ดแห่งเสียง',
    titleEn: 'A seed of voice',
    message: 'เสียงแรกของคุณปลุกเมล็ดวิเศษให้ตื่นแล้ว',
    messageEn: 'Your first voice woke a tiny magic seed.',
  ),
  2: StreakDayCopy(
    title: 'เมล็ดกำลังตื่น',
    titleEn: 'The seed is waking',
    message: 'การกลับมาพูดวันนี้ เติมพลังให้เมล็ดอีกครั้ง',
    messageEn: 'Coming back to speak today feeds the seed again.',
  ),
  3: StreakDayCopy(
    title: 'หน่อแรกถือกำเนิด',
    titleEn: 'The first sprout is born',
    message: 'สามวันแห่งการลงมือพูด ปลุกหน่อแห่งความกล้าให้ผลิแล้ว',
    messageEn: 'Three days of speaking have woken a brave little sprout.',
  ),
  4: StreakDayCopy(
    title: 'หน่อรับแสงวันใหม่',
    titleEn: 'A sprout in new light',
    message: 'ทุกคำที่ลองพูด ช่วยให้หน่อเล็กค่อย ๆ ตั้งตรง',
    messageEn: 'Every word you try helps the sprout stand a little taller.',
  ),
  5: StreakDayCopy(
    title: 'รากเริ่มยึดผืนดิน',
    titleEn: 'Roots take hold',
    message: 'จังหวะการฝึกของคุณกำลังช่วยให้รากหยั่งลึกขึ้น',
    messageEn: 'Your practice rhythm is helping the roots grow deeper.',
  ),
  6: StreakDayCopy(
    title: 'ใบแรกใกล้ผลิ',
    titleEn: 'The first leaf is near',
    message: 'หน่อแห่งความกล้าพร้อมคลี่ใบใหม่ในอีกไม่นาน',
    messageEn: 'The brave sprout is almost ready to open a new leaf.',
  ),
  7: StreakDayCopy(
    title: 'ใบแรกของคุณ',
    titleEn: 'Your first leaf',
    message: 'หนึ่งสัปดาห์แห่งการฝึก ทำให้ใบแรกค่อย ๆ คลี่รับแสง',
    messageEn: 'A week of practice helped your first leaf open to the light.',
  ),
  8: StreakDayCopy(
    title: 'ต้นอ่อนแห่งเสียง',
    titleEn: 'A young tree of voice',
    message: 'ต้นอ่อนกำลังฟังเสียงของคุณและเติบโตไปพร้อมกัน',
    messageEn:
        'The young tree is listening to your voice and growing with you.',
  ),
  9: StreakDayCopy(
    title: 'ใบอ่อนรับสายลม',
    titleEn: 'Young leaves in the wind',
    message: 'การฝึกวันนี้พัดพาความมั่นใจมาให้ต้นอ่อน',
    messageEn: 'Today’s practice brings confidence to the young tree.',
  ),
  10: StreakDayCopy(
    title: 'สิบวันแห่งการพูด',
    titleEn: 'Ten days of speaking',
    message: 'ทุกวันที่ลองออกเสียง กำลังเติมเรื่องราวให้ต้นไม้นี้',
    messageEn: 'Every day you speak adds a new story to this tree.',
  ),
  11: StreakDayCopy(
    title: 'ยอดใหม่กำลังมา',
    titleEn: 'A new shoot is coming',
    message: 'เสียงในวันนี้ช่วยให้ยอดอ่อนค่อย ๆ ชูขึ้นรับแสง',
    messageEn: 'Today’s voice helps the new shoot reach toward the light.',
  ),
  12: StreakDayCopy(
    title: 'เสียงหล่อเลี้ยงใบ',
    titleEn: 'Voice feeds the leaves',
    message: 'แต่ละประโยคคือหยดน้ำเล็ก ๆ ที่ช่วยหล่อเลี้ยงต้นอ่อน',
    messageEn: 'Each sentence is a drop of water for the young tree.',
  ),
  13: StreakDayCopy(
    title: 'ประกายก่อนใบสีทอง',
    titleEn: 'A spark before gold',
    message: 'เสียงวันนี้แต้มประกายเล็ก ๆ ลงบนยอดอ่อน',
    messageEn: 'Today’s voice adds a tiny spark to the young tip.',
  ),
  14: StreakDayCopy(
    title: 'ใบสีทองใบแรก',
    titleEn: 'The first golden leaf',
    message: 'สองสัปดาห์ที่กลับมาฝึก ทำให้ใบพิเศษเปล่งประกาย',
    messageEn: 'Two weeks of coming back made a special leaf shine.',
  ),
  15: StreakDayCopy(
    title: 'กิ่งแรกเริ่มแข็งแรง',
    titleEn: 'The first branch grows strong',
    message: 'ประโยควันนี้เติมความแข็งแรงให้กิ่งแรกของคุณ',
    messageEn: 'Today’s sentence makes your first branch stronger.',
  ),
  16: StreakDayCopy(
    title: 'กิ่งอ่อนรับน้ำค้าง',
    titleEn: 'A branch in the dew',
    message: 'การฝึกสั้น ๆ วันนี้ช่วยหล่อเลี้ยงกิ่งให้สดชื่น',
    messageEn: 'Even a short practice today keeps the branch fresh.',
  ),
  17: StreakDayCopy(
    title: 'ใบใหม่ข้างกิ่งแรก',
    titleEn: 'New leaves on the first branch',
    message: 'เสียงที่คุณเปล่งออกมา เปิดทางให้ใบใหม่ค่อย ๆ เติบโต',
    messageEn: 'The voice you speak today opens the way for new leaves.',
  ),
  18: StreakDayCopy(
    title: 'จังหวะเสียงที่ต่อเนื่อง',
    titleEn: 'A steady rhythm of voice',
    message: 'วันนี้คุณพาต้นไม้เดินหน้าด้วยอีกหนึ่งจังหวะ',
    messageEn: 'Today you moved the tree forward by one more beat.',
  ),
  19: StreakDayCopy(
    title: 'กิ่งแห่งประโยค',
    titleEn: 'A branch of sentences',
    message: 'แต่ละประโยคกำลังต่อยอดเป็นกิ่งที่ยาวขึ้น',
    messageEn: 'Each sentence stretches the branch a little farther.',
  ),
  20: StreakDayCopy(
    title: 'ยี่สิบวันของคุณ',
    titleEn: 'Your twenty days',
    message: 'การกลับมาครั้งนี้เพิ่มวงปีเล็ก ๆ ให้ต้นไม้แห่งเสียง',
    messageEn: 'Coming back today added a tiny ring to the tree of voice.',
  ),
  21: StreakDayCopy(
    title: 'สามสัปดาห์ที่เติบโต',
    titleEn: 'Three weeks of growth',
    message: 'ต้นไม้จดจำทุกครั้งที่คุณเลือกลองพูด',
    messageEn: 'The tree remembers every time you chose to speak.',
  ),
  22: StreakDayCopy(
    title: 'ใบไหวตามน้ำเสียง',
    titleEn: 'Leaves move with your voice',
    message: 'น้ำเสียงวันนี้ทำให้ใบไม้เคลื่อนไหวอย่างมีชีวิตชีวา',
    messageEn: 'Today’s voice makes the leaves move with life.',
  ),
  23: StreakDayCopy(
    title: 'กิ่งใหม่กำลังกางออก',
    titleEn: 'A new branch is opening',
    message: 'แต่ละคำที่ฝึกต่อยอดกิ่งให้รองรับประโยคใหม่',
    messageEn: 'Each practiced word helps the branch hold new sentences.',
  ),
  24: StreakDayCopy(
    title: 'ร่มเงาเริ่มกว้างขึ้น',
    titleEn: 'The shade grows wider',
    message: 'ต้นไม้ค่อย ๆ แผ่กิ่งจากความตั้งใจที่คุณมอบให้',
    messageEn: 'The tree spreads its branches from the care you give it.',
  ),
  25: StreakDayCopy(
    title: 'เสียงพากิ่งเติบโต',
    titleEn: 'Voice grows the branch',
    message: 'วันนี้กิ่งเล็กได้รับพลังจากการออกเสียงอีกครั้ง',
    messageEn: 'The small branch gained energy from your voice again.',
  ),
  26: StreakDayCopy(
    title: 'แสงอุ่นบนยอดไม้',
    titleEn: 'Warm light on the crown',
    message: 'อีกหนึ่งวันของการฝึก เติมแสงอุ่นให้ยอดไม้',
    messageEn: 'Another day of practice warms the top of the tree.',
  ),
  27: StreakDayCopy(
    title: 'ตาดอกเล็ก ๆ',
    titleEn: 'A tiny flower bud',
    message: 'ความสม่ำเสมอของคุณกำลังพาตาดอกแรกเข้ามาใกล้',
    messageEn: 'Your consistency is bringing the first bud closer.',
  ),
  28: StreakDayCopy(
    title: 'กิ่งพร้อมผลิดอก',
    titleEn: 'Ready to bloom',
    message: 'กิ่งแข็งแรงพอจะโอบรับดอกเล็กที่กำลังมา',
    messageEn: 'The branch is strong enough to hold a coming flower.',
  ),
  29: StreakDayCopy(
    title: 'ก่อนดอกแรกบาน',
    titleEn: 'Just before the first bloom',
    message: 'เสียงวันนี้เติมประกายสุดท้ายให้ตาดอกของคุณ',
    messageEn: 'Today’s voice adds the last spark to your bud.',
  ),
  30: StreakDayCopy(
    title: 'ดอกแรกผลิบาน',
    titleEn: 'The first flower blooms',
    message: 'สามสิบวันแห่งการลงมือพูด แต้มสีใหม่ให้ต้นไม้ทั้งต้น',
    messageEn: 'Thirty days of speaking painted a new color on the tree.',
  ),
  31: StreakDayCopy(
    title: 'ร่องรอยบนกลีบดอก',
    titleEn: 'Marks on the petals',
    message: 'กลีบดอกเก็บร่องรอยของทุกวันที่คุณเคยฝึก',
    messageEn: 'The petals keep a trace of every day you practiced.',
  ),
  32: StreakDayCopy(
    title: 'กลีบดอกเริ่มคลี่',
    titleEn: 'Petals begin to open',
    message: 'ทุกคำที่ลองพูด ช่วยให้กลีบดอกเปิดกว้างขึ้น',
    messageEn: 'Every word you try helps the petals open wider.',
  ),
  33: StreakDayCopy(
    title: 'กลิ่นหอมของความกล้า',
    titleEn: 'The scent of courage',
    message: 'การลงมือฝึกวันนี้เติมความสดใสให้ดอกไม้',
    messageEn: 'Practicing today makes the flower brighter.',
  ),
  34: StreakDayCopy(
    title: 'ดอกไม้รับเสียงใหม่',
    titleEn: 'The flower hears a new voice',
    message: 'น้ำเสียงอีกแบบที่คุณลอง ช่วยแต่งสีให้กลีบดอก',
    messageEn: 'A new tone you try adds color to the petals.',
  ),
  35: StreakDayCopy(
    title: 'ห้าสัปดาห์บนเส้นทาง',
    titleEn: 'Five weeks on the path',
    message: 'ทุกวันที่ผ่านมาเรียงตัวเป็นเรือนยอดเล็กของคุณ',
    messageEn: 'The days so far have grown into your small canopy.',
  ),
  36: StreakDayCopy(
    title: 'ละอองทองรอบดอก',
    titleEn: 'Gold dust around the bloom',
    message: 'การออกเสียงวันนี้เติมประกายบางเบารอบต้นไม้',
    messageEn: 'Speaking today adds a soft sparkle around the tree.',
  ),
  37: StreakDayCopy(
    title: 'ดอกแรกบนกิ่งแข็งแรง',
    titleEn: 'A bloom on a strong branch',
    message: 'วันนี้ต้นไม้เก็บอีกหนึ่งประโยคไว้บนกิ่ง',
    messageEn: 'Today the tree kept one more sentence on its branch.',
  ),
  38: StreakDayCopy(
    title: 'แสงลอดผ่านกลีบ',
    titleEn: 'Light through the petals',
    message: 'ช่วงเวลาที่คุณฝึก ทำให้ต้นไม้ต้นนี้สว่างขึ้น',
    messageEn: 'The time you practice makes this tree brighter.',
  ),
  39: StreakDayCopy(
    title: 'ตาดอกซ่อนใต้ใบ',
    titleEn: 'A bud under the leaves',
    message: 'ตาดอกใหม่กำลังรอเสียงของคุณปลุกให้ตื่น',
    messageEn: 'A new bud is waiting for your voice to wake it.',
  ),
  40: StreakDayCopy(
    title: 'สี่สิบวันแห่งเสียง',
    titleEn: 'Forty days of voice',
    message: 'ต้นไม้ของคุณมีเรื่องราวเพิ่มขึ้นอีกหนึ่งบทแล้ว',
    messageEn: 'Your tree has gained one more chapter of story.',
  ),
  41: StreakDayCopy(
    title: 'กลีบไหวรับจังหวะ',
    titleEn: 'Petals keep the beat',
    message: 'จังหวะการพูดวันนี้พากลีบดอกเอนรับสายลม',
    messageEn: 'Today’s speaking rhythm lets the petals lean with the wind.',
  ),
  42: StreakDayCopy(
    title: 'หกสัปดาห์ที่ดูแลกัน',
    titleEn: 'Six weeks of care',
    message: 'คุณกลับมาดูแลทั้งเสียงของตัวเองและต้นไม้อีกวัน',
    messageEn: 'You came back to care for your voice and the tree again.',
  ),
  43: StreakDayCopy(
    title: 'สีใหม่บนกลีบดอก',
    titleEn: 'A new color on the petals',
    message: 'คำที่คุณลองใช้วันนี้ แต้มสีใหม่ให้กลีบดอก',
    messageEn: 'The words you try today paint a new color on the petals.',
  ),
  44: StreakDayCopy(
    title: 'กิ่งดอกแข็งแรงขึ้น',
    titleEn: 'The flowering branch grows strong',
    message: 'การฝึกครั้งนี้ช่วยประคองดอกไม้ให้ยืนรับแสง',
    messageEn: 'This practice helps the flower stand in the light.',
  ),
  45: StreakDayCopy(
    title: 'ครึ่งทางสู่ผลแรก',
    titleEn: 'Halfway to the first fruit',
    message: 'ดอกไม้กำลังเก็บพลังเพื่อเติบโตต่อไป',
    messageEn: 'The flower is gathering energy for the next stage.',
  ),
  46: StreakDayCopy(
    title: 'หยดน้ำบนกลีบ',
    titleEn: 'Dew on the petals',
    message: 'ทุกนาทีที่ฝึกเป็นหยดน้ำเลี้ยงดอกให้สดใส',
    messageEn: 'Every minute of practice is dew that keeps the bloom fresh.',
  ),
  47: StreakDayCopy(
    title: 'ดอกไม้หันหาแสง',
    titleEn: 'The flower turns to the light',
    message: 'วันนี้ต้นไม้หันรับแสงพร้อมกับเสียงของคุณ',
    messageEn: 'Today the tree turns to the light with your voice.',
  ),
  48: StreakDayCopy(
    title: 'สวนเล็กมีชีวิตชีวา',
    titleEn: 'A little garden comes alive',
    message: 'อีกหนึ่งบทฝึกทำให้ใบและดอกเคลื่อนไหวพร้อมกัน',
    messageEn: 'Another practice makes the leaves and flowers move together.',
  ),
  49: StreakDayCopy(
    title: 'เจ็ดสัปดาห์แห่งการลอง',
    titleEn: 'Seven weeks of trying',
    message: 'ทุกครั้งที่ลองพูด คุณกำลังให้โอกาสเสียงตัวเอง',
    messageEn: 'Every time you try to speak, you give your voice a chance.',
  ),
  50: StreakDayCopy(
    title: 'ห้าสิบวันแห่งการเติบโต',
    titleEn: 'Fifty days of growth',
    message: 'การฝึกแต่ละวันรวมกันเป็นกิ่งก้านที่งดงาม',
    messageEn: 'Each day’s practice joins into beautiful branches.',
  ),
  51: StreakDayCopy(
    title: 'ดอกไม้เก็บแสง',
    titleEn: 'The flower stores the light',
    message: 'เสียงที่ฝึกวันนี้กำลังสะสมแสงไว้ในกลีบดอก',
    messageEn: 'The voice you practice today stores light in the petals.',
  ),
  52: StreakDayCopy(
    title: 'เกสรลอยตามคำพูด',
    titleEn: 'Pollen rides your words',
    message: 'แต่ละคำพาเกสรเล็ก ๆ เดินทางไปรอบสวน',
    messageEn: 'Each word carries a little pollen around the garden.',
  ),
  53: StreakDayCopy(
    title: 'จากดอกสู่ผล',
    titleEn: 'From flower to fruit',
    message: 'ดอกไม้เริ่มเตรียมตัวสำหรับการเติบโตขั้นต่อไป',
    messageEn: 'The flower is getting ready for the next kind of growth.',
  ),
  54: StreakDayCopy(
    title: 'ยอดไม้รับพลังใหม่',
    titleEn: 'The crown takes new energy',
    message: 'การกลับมาฝึกเติมพลังใหม่ให้ทั้งต้นในวันนี้',
    messageEn: 'Coming back to practice fills the whole tree with energy.',
  ),
  55: StreakDayCopy(
    title: 'ผลเล็กเริ่มเป็นรูป',
    titleEn: 'A small fruit takes shape',
    message: 'ภายในกลีบดอก ผลพวงแรกกำลังเริ่มต้นอย่างเงียบ ๆ',
    messageEn: 'Inside the bloom, the first fruit is quietly beginning.',
  ),
  56: StreakDayCopy(
    title: 'แสงอุ่นโอบผลเล็ก',
    titleEn: 'Warm light around the fruit',
    message: 'เสียงวันนี้ส่งแสงอุ่นไปถึงผลที่กำลังก่อตัว',
    messageEn: 'Today’s voice sends warmth to the fruit taking shape.',
  ),
  57: StreakDayCopy(
    title: 'ผลพวงแรกใกล้แล้ว',
    titleEn: 'The first fruit is near',
    message: 'ต้นไม้กำลังเปลี่ยนพลังจากดอกเป็นผล',
    messageEn: 'The tree is turning flower energy into fruit.',
  ),
  58: StreakDayCopy(
    title: 'กิ่งพร้อมรับผล',
    titleEn: 'The branch can hold fruit',
    message: 'กิ่งที่คุณดูแลพร้อมรองรับผลพวงแรกแล้ว',
    messageEn: 'The branch you cared for is ready for the first fruit.',
  ),
  59: StreakDayCopy(
    title: 'คืนก่อนผลแรก',
    titleEn: 'The night before first fruit',
    message: 'อีกหนึ่งวันของการฝึกพาต้นไม้มาถึงตรงนี้',
    messageEn: 'One more day of practice brought the tree to this moment.',
  ),
  60: StreakDayCopy(
    title: 'ผลแห่งการสื่อสาร',
    titleEn: 'The fruit of communication',
    message: 'หกสิบวันแห่งการลงมือพูด ผลพวงแรกเติบโตแล้ว',
    messageEn: 'Sixty days of speaking grew the first fruit.',
  ),
  61: StreakDayCopy(
    title: 'เช้าแรกของผลพวง',
    titleEn: 'The fruit’s first morning',
    message: 'ผลแรกกำลังรับพลังจากเสียงที่คุณฝึกในวันนี้',
    messageEn: 'The first fruit is taking energy from today’s voice.',
  ),
  62: StreakDayCopy(
    title: 'ประกายทองชัดขึ้น',
    titleEn: 'The gold shines brighter',
    message: 'เสียงวันนี้เติมประกายใหม่บนผลสีทอง',
    messageEn: 'Today’s voice adds a new sparkle to the golden fruit.',
  ),
  63: StreakDayCopy(
    title: 'เก้าสัปดาห์ของคุณ',
    titleEn: 'Your nine weeks',
    message: 'ทุกสัปดาห์ที่ผ่านมารวมกันเป็นภาพการเติบโตนี้',
    messageEn: 'Every week so far has become this picture of growth.',
  ),
  64: StreakDayCopy(
    title: 'กิ่งโอบผลสีทอง',
    titleEn: 'A branch holds golden fruit',
    message: 'ประโยควันนี้ช่วยให้กิ่งประคองผลได้มั่นคงขึ้น',
    messageEn: 'Today’s sentence helps the branch hold the fruit steady.',
  ),
  65: StreakDayCopy(
    title: 'แสงสะท้อนบนผล',
    titleEn: 'Light on the fruit',
    message: 'คำที่คุณฝึกเติมประกายเล็ก ๆ บนผลสีทอง',
    messageEn: 'The words you practice add a tiny gleam to the gold.',
  ),
  66: StreakDayCopy(
    title: 'ผลพวงรับสายลม',
    titleEn: 'Fruit in the breeze',
    message: 'จังหวะการพูดวันนี้พาผลไม้ไหวไปตามลม',
    messageEn: 'Today’s speaking rhythm lets the fruit sway in the wind.',
  ),
  67: StreakDayCopy(
    title: 'รากส่งพลังถึงยอด',
    titleEn: 'Roots feed the crown',
    message: 'การฝึกสม่ำเสมอส่งพลังจากรากขึ้นสู่ทุกกิ่ง',
    messageEn: 'Steady practice sends energy from the roots to every branch.',
  ),
  68: StreakDayCopy(
    title: 'เสียงเติมรสให้ผล',
    titleEn: 'Voice flavors the fruit',
    message: 'แต่ละคำที่ลองช่วยให้ผลพวงมีเรื่องราวมากขึ้น',
    messageEn: 'Each word you try gives the fruit more story.',
  ),
  69: StreakDayCopy(
    title: 'ผลพวงเล่าเรื่อง',
    titleEn: 'The fruit tells a story',
    message: 'เสียงที่ฝึกวันนี้กลายเป็นอีกเรื่องราวบนผลพวง',
    messageEn:
        'The voice you practiced today became another story on the fruit.',
  ),
  70: StreakDayCopy(
    title: 'เจ็ดสิบวันแห่งการฝึก',
    titleEn: 'Seventy days of practice',
    message: 'ทุกวันที่เลือกฝึกช่วยต่อเรื่องราวของต้นไม้',
    messageEn: 'Every day you choose to practice continues the tree’s story.',
  ),
  71: StreakDayCopy(
    title: 'ผลใหม่ข้างพวงแรก',
    titleEn: 'New fruit beside the first',
    message: 'การกลับมาวันนี้เปิดพื้นที่ให้ผลใหม่เริ่มก่อตัว',
    messageEn: 'Coming back today made room for new fruit to begin.',
  ),
  72: StreakDayCopy(
    title: 'ประกายจากทุกประโยค',
    titleEn: 'A spark from every sentence',
    message: 'ทุกประโยคที่ฝึกทิ้งประกายไว้ตามกิ่งไม้',
    messageEn: 'Every practiced sentence leaves a spark along the branches.',
  ),
  73: StreakDayCopy(
    title: 'ใบไม้โอบร่มเงา',
    titleEn: 'Leaves make a wider shade',
    message: 'ต้นไม้แผ่ร่มเงากว้างขึ้นจากการดูแลของคุณ',
    messageEn: 'The tree’s shade grows wider from the care you give.',
  ),
  74: StreakDayCopy(
    title: 'ผลพวงเติบโตต่อ',
    titleEn: 'The fruit keeps growing',
    message: 'เสียงวันนี้หล่อเลี้ยงผลพวงให้ค่อย ๆ เติบโต',
    messageEn: 'Today’s voice keeps nourishing the fruit as it grows.',
  ),
  75: StreakDayCopy(
    title: 'สามในสี่ของร้อยวัน',
    titleEn: 'Three quarters of a hundred',
    message: 'เส้นทางที่คุณสร้างมีทั้งราก กิ่ง ดอก และผลแล้ว',
    messageEn:
        'The path you built now has roots, branches, flowers, and fruit.',
  ),
  76: StreakDayCopy(
    title: 'น้ำค้างบนผลสีทอง',
    titleEn: 'Dew on golden fruit',
    message: 'ช่วงเวลาฝึกวันนี้เพิ่มความสดชื่นให้ต้นไม้',
    messageEn: 'The time you practice today freshens the whole tree.',
  ),
  77: StreakDayCopy(
    title: 'สิบเอ็ดสัปดาห์ร่วมกัน',
    titleEn: 'Eleven weeks together',
    message: 'ต้นไม้เติบโตมากับทุกวันที่คุณแวะมาฝึก',
    messageEn: 'The tree has grown with every day you came to practice.',
  ),
  78: StreakDayCopy(
    title: 'กิ่งก้านเต็มเรื่องราว',
    titleEn: 'Branches full of stories',
    message: 'แต่ละกิ่งเก็บร่องรอยของคำที่คุณเคยลองพูด',
    messageEn: 'Each branch keeps a trace of words you once tried to say.',
  ),
  79: StreakDayCopy(
    title: 'ลมพาเสียงผ่านใบ',
    titleEn: 'Wind carries voice through leaves',
    message: 'เสียงของวันนี้เดินทางผ่านใบและผลไปทั่วทั้งต้น',
    messageEn: 'Today’s voice travels through the leaves and fruit.',
  ),
  80: StreakDayCopy(
    title: 'แปดสิบวันบนเส้นทาง',
    titleEn: 'Eighty days on the path',
    message: 'อีกหนึ่งวันที่ลงมือพูดถูกบันทึกไว้ในวงปี',
    messageEn: 'Another day of speaking is written into the tree’s rings.',
  ),
  81: StreakDayCopy(
    title: 'ผลไม้รับแสงเช้า',
    titleEn: 'Fruit in the morning light',
    message: 'คำที่ฝึกวันนี้เป็นแสงเช้าของผลพวงใหม่',
    messageEn: 'The words you practice today are morning light on new fruit.',
  ),
  82: StreakDayCopy(
    title: 'ยอดไม้แตะท้องฟ้า',
    titleEn: 'The crown touches the sky',
    message: 'การฝึกครั้งนี้พายอดไม้สูงขึ้นอีกนิด',
    messageEn: 'This practice lifts the crown a little closer to the sky.',
  ),
  83: StreakDayCopy(
    title: 'รากลึก กิ่งกว้าง',
    titleEn: 'Deep roots, wide branches',
    message: 'วันที่สะสมไว้ช่วยให้ทั้งรากและกิ่งเติบโตสมดุล',
    messageEn: 'The days you saved help roots and branches grow in balance.',
  ),
  84: StreakDayCopy(
    title: 'สิบสองสัปดาห์แห่งเสียง',
    titleEn: 'Twelve weeks of voice',
    message: 'การฝึกวันนี้เติมเรื่องราวให้ครบอีกหนึ่งสัปดาห์',
    messageEn: 'Today’s practice completes another week of the story.',
  ),
  85: StreakDayCopy(
    title: 'ประกายบนปลายกิ่ง',
    titleEn: 'A spark at the tip',
    message: 'การออกเสียงวันนี้จุดประกายเล็ก ๆ บนยอดไม้',
    messageEn: 'Speaking today lights a tiny spark at the crown.',
  ),
  86: StreakDayCopy(
    title: 'อีกผลกำลังสุกงอม',
    titleEn: 'More fruit is ripening',
    message: 'ผลแห่งการสื่อสารค่อย ๆ เปลี่ยนสีตามวันเวลา',
    messageEn: 'The fruit of communication slowly changes color with time.',
  ),
  87: StreakDayCopy(
    title: 'ต้นไม้เก็บทุกเสียง',
    titleEn: 'The tree keeps every voice',
    message: 'แม้คำสั้น ๆ วันนี้ก็มีที่อยู่บนต้นไม้ของคุณ',
    messageEn: 'Even a short word today has a place on your tree.',
  ),
  88: StreakDayCopy(
    title: 'ร่มเงาที่คุณสร้าง',
    titleEn: 'The shade you made',
    message: 'การกลับมาฝึกเพิ่มร่มเงาอุ่น ๆ ให้สวนนี้',
    messageEn: 'Coming back to practice adds a warm shade to this garden.',
  ),
  89: StreakDayCopy(
    title: 'เสียงเดินทางถึงยอด',
    titleEn: 'Voice reaches the crown',
    message: 'ประโยควันนี้ส่งพลังจากโคนต้นไปถึงใบสูงสุด',
    messageEn:
        'Today’s sentence sends energy from the roots to the highest leaf.',
  ),
  90: StreakDayCopy(
    title: 'เก้าสิบวันแห่งการลอง',
    titleEn: 'Ninety days of trying',
    message: 'ทุกครั้งที่ลองคือส่วนหนึ่งของต้นไม้ที่เห็นตรงหน้า',
    messageEn: 'Every try is part of the tree standing in front of you.',
  ),
  91: StreakDayCopy(
    title: 'กิ่งไม้รอแสงดาว',
    titleEn: 'Branches wait for starlight',
    message: 'ต้นไม้กำลังสะสมพลังเพื่อรับหมุดหมายครั้งสำคัญ',
    messageEn: 'The tree is gathering energy for a special milestone.',
  ),
  92: StreakDayCopy(
    title: 'ผลสีทองส่องประกาย',
    titleEn: 'Golden fruit gleams',
    message: 'เสียงที่ฝึกวันนี้ทำให้ผลพวงสะท้อนแสงนุ่มนวล',
    messageEn: 'The voice you practiced today makes the fruit glow softly.',
  ),
  93: StreakDayCopy(
    title: 'ผลพวงเรียงรับแสง',
    titleEn: 'Fruit lined up in the light',
    message: 'ประโยควันนี้เรียงเป็นจังหวะ เหมือนผลพวงบนกิ่ง',
    messageEn: 'Today’s sentences line up like fruit along the branch.',
  ),
  94: StreakDayCopy(
    title: 'ใกล้ครบหนึ่งร้อยวัน',
    titleEn: 'Almost one hundred days',
    message: 'เรื่องราวของเมล็ดเล็กกำลังเดินทางสู่บทใหม่',
    messageEn: 'The little seed’s story is heading into a new chapter.',
  ),
  95: StreakDayCopy(
    title: 'ดาวรวมตัวเหนือกิ่ง',
    titleEn: 'Stars gather above the branches',
    message: 'ทุกเสียงที่สะสมกำลังกลายเป็นแสงรอวันสำคัญ',
    messageEn: 'Every saved voice is turning into light for a special day.',
  ),
  96: StreakDayCopy(
    title: 'สวนเริ่มเปล่งประกาย',
    titleEn: 'The garden begins to shine',
    message: 'ใบ ดอก และผลกำลังเปล่งแสงไปพร้อมกัน',
    messageEn: 'Leaves, flowers, and fruit are shining together.',
  ),
  97: StreakDayCopy(
    title: 'ลมพัดก่อนวันสำคัญ',
    titleEn: 'A breeze before the big day',
    message: 'ต้นไม้ทั้งต้นไหวรับอีกหนึ่งเสียงของคุณ',
    messageEn: 'The whole tree sways to one more sound of your voice.',
  ),
  98: StreakDayCopy(
    title: 'ดาวล้อมกิ่งไม้',
    titleEn: 'Stars around the branches',
    message: 'แสงเล็ก ๆ กำลังรวมตัวรอบกิ่งที่คุณเฝ้าดูแล',
    messageEn: 'Tiny lights are gathering around the branch you tended.',
  ),
  99: StreakDayCopy(
    title: 'คืนก่อนร้อยวัน',
    titleEn: 'The night before day 100',
    message: 'ทุกกิ่งกำลังเก็บแสงจากการฝึกของคุณไว้',
    messageEn: 'Every branch is keeping the light from your practice.',
  ),
  100: StreakDayCopy(
    title: 'ต้นไม้แห่งเสียง',
    titleEn: 'The tree of voice',
    message: 'เมล็ดวันแรกเติบโตเป็นต้นไม้แห่งเสียง พร้อมแตกกิ่งต่อไป',
    messageEn:
        'The first seed grew into a tree of voice, ready to branch again.',
  ),
};
