class MotivationalTexts {
  // 语录集合 - 可以根据需要添加更多
  static final List<String> texts = [
    "我自愿放弃复习时间并解锁手机软件进行娱乐。",
    "每一次抵抗诱惑，都是对意志力的锻炼。",
    "学习是给自己的投资，每一分钟都有价值。",
    "我深知此刻的学习比短暂的娱乐更重要。",
    "专注是一种能力，我正在培养它。",
    "手机不会跑，知识要趁早。",
    "每多学一分钟，就离目标更近一步。",
  ];

  // 初始励志语录（供开发/测试参考），运行时可通过应用内编辑并保存到 SharedPreferences
  static const List<String> defaultMotivationalTexts = [
    "今天也是充实的一天，专注当下。",
    "少即是多，关闭干扰，完成目标。",
    "每次专注都是对未来的投资。",
    "从小目标开始，积少成多。",
  ];

  // 随机获取一条语录
  static String getRandomText() {
    final random = DateTime.now().millisecond % texts.length;
    return texts[random];
  }

  // 获取打乱顺序的字符数组（用于逐字验证）
  static List<String> getShuffledChars(String text) {
    final chars = text.split('');
    chars.shuffle();
    return chars;
  }
}