import '../../../domain/entities/entities.dart';

VocabDrillWord _w(String word, String meaningTh, [String pronunciation = '']) {
  return VocabDrillWord(
    word: word,
    pronunciation: pronunciation,
    meaningTh: meaningTh,
  );
}

/// End-of-lesson Vocab Drill lists for Clear English phonics (`pron_phonics_*`).
/// Words match each lesson's models + transfer + phrase.
abstract final class PronunciationPhonicsDrill {
  static List<VocabDrillWord>? wordsFor(String lessonId) => _byId[lessonId];

  static final _byId = <String, List<VocabDrillWord>>{
    'pron_phonics_01_first_code': [
      _w('am', 'เป็น / คือ', 'แอม'),
      _w('mat', 'เสื่อ', 'แมท'),
      _w('sat', 'นั่ง', 'แซท'),
      _w('at', 'ที่', 'แอท'),
      _w('a mat', 'เสื่อผืนหนึ่ง', 'อะ แมท'),
    ],
    'pron_phonics_02_more_words': [
      _w('map', 'แผนที่', 'แมพ'),
      _w('sit', 'นั่ง', 'ซิท'),
      _w('pin', 'เข็มหมุด', 'พิน'),
      _w('pan', 'กระทะ', 'แพน'),
      _w('a pin', 'เข็มหมุดอันหนึ่ง', 'อะ พิน'),
    ],
    'pron_phonics_03_short_e': [
      _w('pen', 'ปากกา', 'เพ็น'),
      _w('net', 'ตาข่าย', 'เน็ท'),
      _w('cat', 'แมว', 'แคท'),
      _w('pet', 'สัตว์เลี้ยง', 'เพ็ท'),
      _w('a pen', 'ปากกาด้ามหนึ่ง', 'อะ เพ็น'),
    ],
    'pron_phonics_04_short_o': [
      _w('hot', 'ร้อน', 'ฮอท'),
      _w('hop', 'กระโดด', 'ฮ็อป'),
      _w('pot', 'หม้อ', 'พ็อท'),
      _w('top', 'ยอด / ด้านบน', 'ท็อป'),
      _w('a pot', 'หม้อใบหนึ่ง', 'อะ พ็อท'),
    ],
    'pron_phonics_05_short_u': [
      _w('cup', 'ถ้วย', 'คัพ'),
      _w('mug', 'แก้วหู', 'มัก'),
      _w('dog', 'สุนัข', 'ด็อก'),
      _w('mud', 'โคลน', 'มัด'),
      _w('a cup', 'ถ้วยใบหนึ่ง', 'อะ คัพ'),
    ],
    'pron_phonics_06_more_sounds': [
      _w('fan', 'พัด', 'แฟน'),
      _w('leg', 'ขา', 'เลก'),
      _w('red', 'สีแดง', 'เรด'),
      _w('run', 'วิ่ง', 'รัน'),
      _w('a red pen', 'ปากกาสีแดง', 'อะ เรด เพ็น'),
    ],
    'pron_phonics_07_first_sound': [
      _w('wet', 'เปียก', 'เว็ท'),
      _w('van', 'รถตู้', 'แวน'),
      _w('jam', 'แยม', 'แจม'),
      _w('jet', 'เครื่องบินเจ็ต', 'เจ็ท'),
      _w('a van', 'รถตู้คันหนึ่ง', 'อะ แวน'),
    ],
    'pron_phonics_08_basic_code': [
      _w('yes', 'ใช่', 'เยส'),
      _w('zip', 'ซิป', 'ซิพ'),
      _w('zap', 'ช็อต', 'แซพ'),
      _w('yet', 'ยัง', 'เย็ท'),
      _w('a red zip', 'ซิปสีแดง', 'อะ เรด ซิพ'),
    ],
    'pron_phonics_09_two_sounds': [
      _w('box', 'กล่อง', 'บ็อกซ์'),
      _w('six', 'หก', 'ซิกซ์'),
      _w('quit', 'เลิก', 'ควิท'),
      _w('mix', 'ผสม', 'มิกซ์'),
      _w('a box', 'กล่องใบหนึ่ง', 'อะ บ็อกซ์'),
    ],
    'pron_phonics_10_first_phrases': [
      _w('a red pen', 'ปากกาสีแดง', 'อะ เรด เพ็น'),
      _w('a big map', 'แผนที่ใหญ่', 'อะ บิ๊ก แมพ'),
      _w('a hot pot', 'หม้อร้อน', 'อะ ฮอท พ็อท'),
      _w('a red bag', 'กระเป๋าสีแดง', 'อะ เรด แบ็ก'),
    ],
    'pron_phonics_11_sh': [
      _w('ship', 'เรือ', 'ชิพ'),
      _w('shop', 'ร้าน', 'ช็อป'),
      _w('fish', 'ปลา', 'ฟิช'),
      _w('shut', 'ปิด', 'ชัท'),
      _w('a fish', 'ปลาตัวหนึ่ง', 'อะ ฟิช'),
    ],
    'pron_phonics_12_ch': [
      _w('chip', 'ชิป / มันฝรั่งทอด', 'ชิพ'),
      _w('chat', 'คุย', 'แชท'),
      _w('chin', 'คาง', 'ชิน'),
      _w('chop', 'สับ', 'ช็อป'),
      _w('a chip', 'ชิปชิ้นหนึ่ง', 'อะ ชิพ'),
    ],
    'pron_phonics_13_th': [
      _w('thin', 'ผอม / บาง', 'ธิน'),
      _w('this', 'นี่', 'ดิส'),
      _w('that', 'นั่น', 'แดท'),
      _w('than', 'กว่า', 'แดน'),
      _w('this map', 'แผนที่นี้', 'ดิส แมพ'),
    ],
    'pron_phonics_14_ng_nk': [
      _w('sing', 'ร้องเพลง', 'ซิง'),
      _w('ring', 'แหวน', 'ริง'),
      _w('sink', 'อ่างล้างจาน', 'ซิงค์'),
      _w('pink', 'สีชมพู', 'พิงค์'),
      _w('a pink bag', 'กระเป๋าสีชมพู', 'อะ พิงค์ แบ็ก'),
    ],
    'pron_phonics_15_a_e': [
      _w('cap', 'หมวก', 'แคพ'),
      _w('cape', 'เสื้อคลุม', 'เคพ'),
      _w('tap', 'ก๊อกน้ำ', 'แทพ'),
      _w('tape', 'เทป', 'เทพ'),
      _w('made', 'ทำ / สร้าง', 'เมด'),
      _w('a cape', 'เสื้อคลุมตัวหนึ่ง', 'อะ เคพ'),
    ],
    'pron_phonics_16_i_e': [
      _w('kit', 'ชุดอุปกรณ์', 'คิท'),
      _w('kite', 'ว่าว', 'ไคท์'),
      _w('pin', 'เข็มหมุด', 'พิน'),
      _w('pine', 'ต้นสน', 'ไพน์'),
      _w('ride', 'ขี่', 'ไรด์'),
      _w('a kite', 'ว่าวตัวหนึ่ง', 'อะ ไคท์'),
    ],
    'pron_phonics_17_o_e': [
      _w('hop', 'กระโดด', 'ฮ็อป'),
      _w('hope', 'หวัง', 'โฮพ'),
      _w('not', 'ไม่', 'น็อท'),
      _w('note', 'โน้ต', 'โนท'),
      _w('home', 'บ้าน', 'โฮม'),
      _w('a note', 'โน้ตแผ่นหนึ่ง', 'อะ โนท'),
    ],
    'pron_phonics_18_ee_ea': [
      _w('see', 'เห็น', 'ซี'),
      _w('seed', 'เมล็ด', 'ซีด'),
      _w('tea', 'ชา', 'ที'),
      _w('eat', 'กิน', 'อีท'),
      _w('team', 'ทีม', 'ทีม'),
      _w('green tea', 'ชาเขียว', 'กรีน ที'),
    ],
    'pron_phonics_19_ai_ay': [
      _w('rain', 'ฝน', 'เรน'),
      _w('train', 'รถไฟ', 'เทรน'),
      _w('day', 'วัน', 'เดย์'),
      _w('play', 'เล่น', 'เพลย์'),
      _w('paid', 'จ่ายแล้ว', 'เพด'),
      _w('a train', 'รถไฟขบวนหนึ่ง', 'อะ เทรน'),
    ],
    'pron_phonics_20_oa': [
      _w('boat', 'เรือ', 'โบท'),
      _w('coat', 'เสื้อโค้ท', 'โคท'),
      _w('road', 'ถนน', 'โรด'),
      _w('soap', 'สบู่', 'โซพ'),
      _w('a boat', 'เรือลำหนึ่ง', 'อะ โบท'),
    ],
  };
}
