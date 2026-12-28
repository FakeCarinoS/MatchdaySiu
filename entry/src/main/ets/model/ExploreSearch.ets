import { nameKey } from './NameCatalog';

interface McAliasEntry {
  key: string;
  target: string;
}

const SEARCH_ALIASES: McAliasEntry[] = [
  { key: 'C罗', target: 'Cristiano Ronaldo' },
  { key: '总裁', target: 'Cristiano Ronaldo' },
  { key: 'CR7', target: 'Cristiano Ronaldo' },
  { key: '梅西', target: 'Lionel Messi' },
  { key: '梅老板', target: 'Lionel Messi' },
  { key: '球王', target: 'Lionel Messi' },
  { key: 'LM10', target: 'Lionel Messi' },
  { key: '内马尔', target: 'Neymar' },
  { key: '内少', target: 'Neymar' },
  { key: '姆巴佩', target: 'Kylian Mbappe' },
  { key: '姆总', target: 'Kylian Mbappe' },
  { key: '姆总监', target: 'Kylian Mbappe' },
  { key: '神龟', target: 'Kylian Mbappe' },
  { key: '哈兰德', target: 'Erling Haaland' },
  { key: '魔人', target: 'Erling Haaland' },
  { key: '魔人布欧', target: 'Erling Haaland' },
  { key: '莱万', target: 'Robert Lewandowski' },
  { key: '凯恩', target: 'Harry Kane' },
  { key: '孙兴慜', target: 'Son Heung-min' },
  { key: '孙哥', target: 'Son Heung-min' },
  { key: '萨拉赫', target: 'Mohamed Salah' },
  { key: '埃及法老', target: 'Mohamed Salah' },
  { key: '格列兹曼', target: 'Antoine Griezmann' },
  { key: '格子', target: 'Antoine Griezmann' },
  { key: 'B费', target: 'Bruno Fernandes' },
  { key: '大B哥', target: 'Bruno Fernandes' },
  { key: '魔笛', target: 'Luka Modric' },
  { key: '莫德里奇', target: 'Luka Modric' },
  { key: 'KDB', target: 'Kevin De Bruyne' },
  { key: '丁丁', target: 'Kevin De Bruyne' },
  { key: '德布劳内', target: 'Kevin De Bruyne' },
  { key: 'B席', target: 'Bernardo Silva' },
  { key: '福登', target: 'Phil Foden' },
  { key: '太子', target: 'Phil Foden' },
  { key: '摇子', target: 'Jack Grealish' },
  { key: '多库', target: 'Jeremy Doku' },
  { key: '格瓦', target: 'Josko Gvardiol' },
  { key: '格瓦迪奥尔', target: 'Josko Gvardiol' },
  { key: '沃克', target: 'Kyle Walker' },
  { key: '阿克', target: 'Nathan Ake' },
  { key: '斯通斯', target: 'John Stones' },
  { key: '鲁本', target: 'Ruben Dias' },
  { key: '埃德森', target: 'Ederson' },
  { key: '罗德里', target: 'Rodri' },
  { key: 'VVD', target: 'Virgil van Dijk' },
  { key: '范戴克', target: 'Virgil van Dijk' },
  { key: '范迪克', target: 'Virgil van Dijk' },
  { key: 'TAA', target: 'Trent Alexander-Arnold' },
  { key: '阿诺德', target: 'Trent Alexander-Arnold' },
  { key: '阿利松', target: 'Alisson' },
  { key: '若塔', target: 'Diogo Jota' },
  { key: '努涅斯', target: 'Darwin Nunez' },
  { key: '麦卡利斯特', target: 'Alexis Mac Allister' },
  { key: '索博', target: 'Dominik Szoboszlai' },
  { key: '科纳特', target: 'Ibrahima Konate' },
  { key: '萨卡', target: 'Bukayo Saka' },
  { key: '萨宝', target: 'Bukayo Saka' },
  { key: '厄德高', target: 'Martin Odegaard' },
  { key: '赖斯', target: 'Declan Rice' },
  { key: '大米', target: 'Declan Rice' },
  { key: '马丁内利', target: 'Gabriel Martinelli' },
  { key: '热苏斯', target: 'Gabriel Jesus' },
  { key: '萨利巴', target: 'William Saliba' },
  { key: '加布里埃尔', target: 'Gabriel Magalhaes' },
  { key: '廷贝尔', target: 'Jurrien Timber' },
  { key: '白本', target: 'Ben White' },
  { key: '拉亚', target: 'David Raya' },
  { key: '若鸟', target: 'Jorginho' },
  { key: '哈弗茨', target: 'Kai Havertz' },
  { key: '特罗萨德', target: 'Leandro Trossard' },
  { key: '帕尔默', target: 'Cole Palmer' },
  { key: '泡沫', target: 'Cole Palmer' },
  { key: '恩佐', target: 'Enzo Fernandez' },
  { key: '凯塞多', target: 'Moises Caicedo' },
  { key: '库库', target: 'Marc Cucurella' },
  { key: '詹皇', target: 'Reece James' },
  { key: '芒特', target: 'Mason Mount' },
  { key: '斯特林', target: 'Raheem Sterling' },
  { key: '杰克逊', target: 'Nicolas Jackson' },
  { key: '加拉格尔', target: 'Conor Gallagher' },
  { key: '马奎尔', target: 'Harry Maguire' },
  { key: '航母', target: 'Harry Maguire' },
  { key: '拉什', target: 'Marcus Rashford' },
  { key: '拉什福德', target: 'Marcus Rashford' },
  { key: '小麦', target: 'Scott McTominay' },
  { key: '卢克肖', target: 'Luke Shaw' },
  { key: '万比萨卡', target: 'Aaron Wan-Bissaka' },
  { key: '达洛特', target: 'Diogo Dalot' },
  { key: '胖虎', target: 'Casemiro' },
  { key: '卡塞米罗', target: 'Casemiro' },
  { key: '奥纳纳', target: 'Andre Onana' },
  { key: '霍伊伦', target: 'Rasmus Hojlund' },
  { key: '加纳乔', target: 'Alejandro Garnacho' },
  { key: '乌加特', target: 'Manuel Ugarte' },
  { key: '齐尔克泽', target: 'Joshua Zirkzee' },
  { key: '利桑德罗', target: 'Lisandro Martinez' },
  { key: '德里赫特', target: 'Matthijs de Ligt' },
  { key: '桑乔', target: 'Jadon Sancho' },
  { key: '青木', target: 'Mason Greenwood' },
  { key: '安东尼', target: 'Antony' },
  { key: '伊萨克', target: 'Alexander Isak' },
  { key: '吉马良斯', target: 'Bruno Guimaraes' },
  { key: '特里皮尔', target: 'Kieran Trippier' },
  { key: '沃特金斯', target: 'Ollie Watkins' },
  { key: '麦金', target: 'John McGinn' },
  { key: '大马丁', target: 'Emiliano Martinez' },
  { key: '三笘薰', target: 'Kaoru Mitoma' },
  { key: '库杜斯', target: 'Mohammed Kudus' },
  { key: '鲍文', target: 'Jarrod Bowen' },
  { key: '麦迪逊', target: 'James Maddison' },
  { key: '罗梅罗', target: 'Cristian Romero' },
  { key: '范德文', target: 'Micky van de Ven' },
  { key: '维卡里奥', target: 'Guglielmo Vicario' },
  { key: '库卢', target: 'Dejan Kulusevski' },
  { key: '贝林', target: 'Jude Bellingham' },
  { key: '贝林厄姆', target: 'Jude Bellingham' },
  { key: '维尼修斯', target: 'Vinicius Junior' },
  { key: '小熊', target: 'Vinicius Junior' },
  { key: '罗德里戈', target: 'Rodrygo' },
  { key: '恩德里克', target: 'Endrick' },
  { key: '居莱尔', target: 'Arda Guler' },
  { key: '小居', target: 'Arda Guler' },
  { key: '巴尔韦德', target: 'Federico Valverde' },
  { key: '楚阿梅尼', target: 'Aurelien Tchouameni' },
  { key: '琼阿梅尼', target: 'Aurelien Tchouameni' },
  { key: '卡马文加', target: 'Eduardo Camavinga' },
  { key: '吕迪格', target: 'Antonio Rudiger' },
  { key: '阿拉巴', target: 'David Alaba' },
  { key: '卡瓦哈尔', target: 'Dani Carvajal' },
  { key: '米利唐', target: 'Eder Militao' },
  { key: '库尔图瓦', target: 'Thibaut Courtois' },
  { key: '卢宁', target: 'Andriy Lunin' },
  { key: '亚马尔', target: 'Lamine Yamal' },
  { key: '小孩', target: 'Lamine Yamal' },
  { key: '佩德里', target: 'Pedri' },
  { key: '加维', target: 'Gavi' },
  { key: '巴尔德', target: 'Alejandro Balde' },
  { key: '库巴西', target: 'Pau Cubarsi' },
  { key: '阿劳霍', target: 'Ronald Araujo' },
  { key: '拉菲', target: 'Raphinha' },
  { key: '拉菲尼亚', target: 'Raphinha' },
  { key: '费兰', target: 'Ferran Torres' },
  { key: '费尔明', target: 'Fermin Lopez' },
  { key: '奥尔莫', target: 'Dani Olmo' },
  { key: '德容', target: 'Frenkie de Jong' },
  { key: '小狮子', target: 'Marc-Andre ter Stegen' },
  { key: '特尔施特根', target: 'Marc-Andre ter Stegen' },
  { key: '登贝莱', target: 'Ousmane Dembele' },
  { key: '登皇', target: 'Ousmane Dembele' },
  { key: '维蒂尼亚', target: 'Vitinha' },
  { key: '阿什拉夫', target: 'Achraf Hakimi' },
  { key: '马尔基尼奥斯', target: 'Marquinhos' },
  { key: '努诺门德斯', target: 'Nuno Mendes' },
  { key: '巴尔科拉', target: 'Bradley Barcola' },
  { key: '穆阿尼', target: 'Randal Kolo Muani' },
  { key: '多纳鲁马', target: 'Gianluigi Donnarumma' },
  { key: '钱多多', target: 'Gianluigi Donnarumma' },
  { key: '穆勒', target: 'Thomas Muller' },
  { key: '二娃', target: 'Thomas Muller' },
  { key: '诺伊尔', target: 'Manuel Neuer' },
  { key: '基米希', target: 'Joshua Kimmich' },
  { key: '鸡哥', target: 'Joshua Kimmich' },
  { key: '格雷茨卡', target: 'Leon Goretzka' },
  { key: '格纳布里', target: 'Serge Gnabry' },
  { key: '萨内', target: 'Leroy Sane' },
  { key: '科曼', target: 'Kingsley Coman' },
  { key: '阿方索', target: 'Alphonso Davies' },
  { key: '于帕', target: 'Dayot Upamecano' },
  { key: '金玟哉', target: 'Kim Min-jae' },
  { key: '穆西亚拉', target: 'Jamal Musiala' },
  { key: '小鹿', target: 'Jamal Musiala' },
  { key: '小飞侠', target: 'Arjen Robben' },
  { key: '罗本', target: 'Arjen Robben' },
  { key: '刀疤', target: 'Franck Ribery' },
  { key: '里贝里', target: 'Franck Ribery' },
  { key: '小猪', target: 'Bastian Schweinsteiger' },
  { key: '队短', target: 'Philipp Lahm' },
  { key: '拉姆', target: 'Philipp Lahm' },
  { key: '阿宽', target: 'Toni Kroos' },
  { key: '托尼老师', target: 'Toni Kroos' },
  { key: '克罗斯', target: 'Toni Kroos' },
  { key: '罗伊斯', target: 'Marco Reus' },
  { key: '小火箭', target: 'Marco Reus' },
  { key: '阿德耶米', target: 'Karim Adeyemi' },
  { key: '吉拉西', target: 'Serhou Guirassy' },
  { key: '布兰特', target: 'Julian Brandt' },
  { key: '科贝尔', target: 'Gregor Kobel' },
  { key: '维尔茨', target: 'Florian Wirtz' },
  { key: '大眼', target: 'Florian Wirtz' },
  { key: '希克', target: 'Patrik Schick' },
  { key: '扎卡', target: 'Granit Xhaka' },
  { key: '格里马尔多', target: 'Alejandro Grimaldo' },
  { key: '弗林蓬', target: 'Jeremie Frimpong' },
  { key: '博尼法斯', target: 'Victor Boniface' },
  { key: '奥蓬达', target: 'Lois Openda' },
  { key: '西蒙斯', target: 'Xavi Simons' },
  { key: '塞斯科', target: 'Benjamin Sesko' },
  { key: '劳姆', target: 'David Raum' },
  { key: '莱奥', target: 'Rafael Leao' },
  { key: '懒王', target: 'Rafael Leao' },
  { key: '特奥', target: 'Theo Hernandez' },
  { key: '迈尼昂', target: 'Mike Maignan' },
  { key: '托莫里', target: 'Fikayo Tomori' },
  { key: '普利西奇', target: 'Christian Pulisic' },
  { key: '美国队长', target: 'Christian Pulisic' },
  { key: '奇克', target: 'Ruben Loftus-Cheek' },
  { key: '赖因德斯', target: 'Tijjani Reijnders' },
  { key: '卡拉布里亚', target: 'Davide Calabria' },
  { key: '劳塔罗', target: 'Lautaro Martinez' },
  { key: '公牛', target: 'Lautaro Martinez' },
  { key: '巴雷拉', target: 'Nicolo Barella' },
  { key: '恰20', target: 'Hakan Calhanoglu' },
  { key: '邓弗里斯', target: 'Denzel Dumfries' },
  { key: '迪马尔科', target: 'Federico Dimarco' },
  { key: '巴斯托尼', target: 'Alessandro Bastoni' },
  { key: '图拉姆', target: 'Marcus Thuram' },
  { key: '索默', target: 'Yann Sommer' },
  { key: '弗拉泰西', target: 'Davide Frattesi' },
  { key: '泽林斯基', target: 'Piotr Zielinski' },
  { key: '弗拉霍维奇', target: 'Dusan Vlahovic' },
  { key: '基耶萨', target: 'Federico Chiesa' },
  { key: '洛卡特利', target: 'Manuel Locatelli' },
  { key: '布雷默', target: 'Gleison Bremer' },
  { key: '什琴斯尼', target: 'Wojciech Szczesny' },
  { key: '伊尔迪兹', target: 'Kenan Yildiz' },
  { key: '奥斯梅恩', target: 'Victor Osimhen' },
  { key: 'K77', target: 'Khvicha Kvaratskhelia' },
  { key: '克瓦拉', target: 'Khvicha Kvaratskhelia' },
  { key: '卢卡库', target: 'Romelu Lukaku' },
  { key: '小魔兽', target: 'Romelu Lukaku' },
  { key: '麦克托米奈', target: 'Scott McTominay' },
  { key: '波利塔诺', target: 'Matteo Politano' },
  { key: '迪洛伦佐', target: 'Giovanni Di Lorenzo' },
  { key: '迪巴拉', target: 'Paulo Dybala' },
  { key: '小魔仙', target: 'Paulo Dybala' },
  { key: '佩莱格里尼', target: 'Lorenzo Pellegrini' },
  { key: '克里斯坦特', target: 'Bryan Cristante' },
  { key: '曼奇尼', target: 'Gianluca Mancini' },
  { key: '因莫比莱', target: 'Ciro Immobile' },
  { key: '米林科维奇', target: 'Sergej Milinkovic-Savic' },
  { key: '扎卡尼', target: 'Mattia Zaccagni' },
  { key: '久保建英', target: 'Takefusa Kubo' },
  { key: '奥亚萨瓦尔', target: 'Mikel Oyarzabal' },
  { key: '尼科威廉姆斯', target: 'Nico Williams' },
  { key: '伊纳基', target: 'Inaki Williams' },
  { key: '奥布拉克', target: 'Jan Oblak' },
  { key: '菲利克斯', target: 'Joao Felix' },
  { key: '略伦特', target: 'Marcos Llorente' },
  { key: '索尔洛特', target: 'Alexander Sorloth' },
  { key: '德保罗', target: 'Rodrigo De Paul' },
  { key: '苏亚雷斯', target: 'Luis Suarez' },
  { key: '苏牙', target: 'Luis Suarez' },
  { key: '伊布', target: 'Zlatan Ibrahimovic' },
  { key: '大奉先', target: 'Zlatan Ibrahimovic' },
  { key: '天使', target: 'Angel Di Maria' },
  { key: '二弟', target: 'Mauro Icardi' },
  { key: '哲科', target: 'Edin Dzeko' },
  { key: '德罗巴', target: 'Didier Drogba' },
  { key: '魔兽', target: 'Didier Drogba' },
  { key: '埃托奥', target: 'Samuel Eto\'o' },
  { key: '猎豹', target: 'Samuel Eto\'o' },
  { key: '小罗', target: 'Ronaldinho' },
  { key: '卡卡', target: 'Kaka' },
  { key: '大罗', target: 'Ronaldo Nazario' },
  { key: '外星人', target: 'Ronaldo Nazario' },
  { key: '小白', target: 'Andres Iniesta' },
  { key: '伊涅斯塔', target: 'Andres Iniesta' },
  { key: '哈维', target: 'Xavi' },
  { key: '布教授', target: 'Sergio Busquets' },
  { key: '皮克', target: 'Gerard Pique' },
  { key: '拉莫斯', target: 'Sergio Ramos' },
  { key: '托雷斯', target: 'Fernando Torres' },
  { key: '圣卡西', target: 'Iker Casillas' },
  { key: '卡西', target: 'Iker Casillas' },
  { key: '劳尔', target: 'Raul' },
  { key: '大圣', target: 'Gareth Bale' },
  { key: '贝尔', target: 'Gareth Bale' },
  { key: '鲁尼', target: 'Wayne Rooney' },
  { key: '小贝', target: 'David Beckham' },
  { key: '贝克汉姆', target: 'David Beckham' },
  { key: '杰拉德', target: 'Steven Gerrard' },
  { key: '兰帕德', target: 'Frank Lampard' },
  { key: '特里', target: 'John Terry' },
  { key: '阿扎尔', target: 'Eden Hazard' },
  { key: '扎球王', target: 'Eden Hazard' },
  { key: '亨利', target: 'Thierry Henry' },
  { key: '冰王子', target: 'Dennis Bergkamp' },
  { key: '坎通纳', target: 'Eric Cantona' },
  { key: '吉格斯', target: 'Ryan Giggs' },
  { key: '斯科尔斯', target: 'Paul Scholes' },
  { key: '欧文', target: 'Michael Owen' },
  { key: '阿圭罗', target: 'Sergio Aguero' },
  { key: '大卫席尔瓦', target: 'David Silva' },
  { key: '亚亚图雷', target: 'Yaya Toure' },
  { key: '博格巴', target: 'Paul Pogba' },
  { key: '马夏尔', target: 'Anthony Martial' },
  { key: '瓦拉内', target: 'Raphael Varane' },
  { key: '林德洛夫', target: 'Victor Lindelof' },
  { key: '德赫亚', target: 'David de Gea' },
  { key: '克洛泽', target: 'Miroslav Klose' },
  { key: '巴拉克', target: 'Michael Ballack' },
  { key: '厄齐尔', target: 'Mesut Ozil' },
  { key: '272', target: 'Mesut Ozil' },
  { key: '格策', target: 'Mario Gotze' },
  { key: '小猪', target: 'Bastian Schweinsteiger' },
  { key: '卡瓦尼', target: 'Edinson Cavani' },
  { key: '佩佩', target: 'Pepe' },
  { key: '科克', target: 'Koke' },
  { key: '巴斯克斯', target: 'Lucas Vazquez' },
  { key: '瓜迪奥拉', target: 'Pep Guardiola' },
  { key: '瓜帅', target: 'Pep Guardiola' },
  { key: '穆里尼奥', target: 'Jose Mourinho' },
  { key: '狂人', target: 'Jose Mourinho' },
  { key: '魔力鸟', target: 'Jose Mourinho' },
  { key: '克洛普', target: 'Jurgen Klopp' },
  { key: '渣叔', target: 'Jurgen Klopp' },
  { key: '安切洛蒂', target: 'Carlo Ancelotti' },
  { key: '安胖', target: 'Carlo Ancelotti' },
  { key: '齐达内', target: 'Zinedine Zidane' },
  { key: '齐祖', target: 'Zinedine Zidane' },
  { key: '弗格森', target: 'Alex Ferguson' },
  { key: '爵爷', target: 'Alex Ferguson' },
  { key: '温格', target: 'Arsene Wenger' },
  { key: '教授', target: 'Arsene Wenger' },
  { key: '孔蒂', target: 'Antonio Conte' },
  { key: '西蒙尼', target: 'Diego Simeone' },
  { key: '匪帅', target: 'Diego Simeone' },
  { key: '恩里克', target: 'Luis Enrique' },
  { key: '阿尔特塔', target: 'Mikel Arteta' },
  { key: '塔帅', target: 'Mikel Arteta' },
  { key: '滕哈赫', target: 'Erik ten Hag' },
  { key: '滕嗨', target: 'Erik ten Hag' },
  { key: '波切蒂诺', target: 'Mauricio Pochettino' },
  { key: '波帅', target: 'Mauricio Pochettino' },
  { key: '图赫尔', target: 'Thomas Tuchel' },
  { key: '纳格尔斯曼', target: 'Julian Nagelsmann' },
  { key: '弗里克', target: 'Hansi Flick' },
  { key: '斯洛特', target: 'Arne Slot' },
  { key: '马雷斯卡', target: 'Enzo Maresca' },
  { key: '阿莫林', target: 'Ruben Amorim' },
  { key: '加斯佩里尼', target: 'Gian Piero Gasperini' },
  { key: '莫塔', target: 'Thiago Motta' },
  { key: '法布雷加斯', target: 'Cesc Fabregas' },
  { key: '索尔斯克亚', target: 'Ole Gunnar Solskjaer' },
  { key: '巴萨', target: 'FC Barcelona' },
  { key: '红蓝', target: 'FC Barcelona' },
  { key: '皇马', target: 'Real Madrid' },
  { key: '银河战舰', target: 'Real Madrid' },
  { key: '曼联', target: 'Manchester United' },
  { key: '红魔', target: 'Manchester United' },
  { key: '曼城', target: 'Manchester City' },
  { key: '蓝月亮', target: 'Manchester City' },
  { key: '利物浦', target: 'Liverpool' },
  { key: '红军', target: 'Liverpool' },
  { key: '阿森纳', target: 'Arsenal' },
  { key: '枪手', target: 'Arsenal' },
  { key: '兵工厂', target: 'Arsenal' },
  { key: '切尔西', target: 'Chelsea' },
  { key: '蓝军', target: 'Chelsea' },
  { key: '热刺', target: 'Tottenham' },
  { key: '马竞', target: 'Atletico Madrid' },
  { key: '床单军团', target: 'Atletico Madrid' },
  { key: '拜仁', target: 'FC Bayern Munich' },
  { key: '南大王', target: 'FC Bayern Munich' },
  { key: '多特', target: 'Borussia Dortmund' },
  { key: '大黄蜂', target: 'Borussia Dortmund' },
  { key: '巴黎', target: 'Paris Saint-Germain' },
  { key: '大巴黎', target: 'Paris Saint-Germain' },
  { key: 'PSG', target: 'Paris Saint-Germain' },
  { key: '尤文', target: 'Juventus' },
  { key: '斑马军团', target: 'Juventus' },
  { key: 'AC米兰', target: 'AC Milan' },
  { key: '米兰', target: 'AC Milan' },
  { key: '国米', target: 'Inter Milan' },
  { key: '蓝黑', target: 'Inter Milan' },
  { key: '那不勒斯', target: 'SSC Napoli' },
  { key: '罗马', target: 'AS Roma' },
  { key: '红狼', target: 'AS Roma' },
  { key: '拉齐奥', target: 'SS Lazio' },
  { key: '蓝鹰', target: 'SS Lazio' },
  { key: '塞维利亚', target: 'Sevilla' },
  { key: '瓦伦西亚', target: 'Valencia' },
  { key: '蝙蝠', target: 'Valencia' },
  { key: '皇家社会', target: 'Real Sociedad' },
  { key: '皇社', target: 'Real Sociedad' },
  { key: '毕尔巴鄂', target: 'Athletic Bilbao' },
  { key: '毕巴', target: 'Athletic Bilbao' },
  { key: '勒沃库森', target: 'Bayer 04 Leverkusen' },
  { key: '药厂', target: 'Bayer 04 Leverkusen' },
  { key: '莱比锡', target: 'RB Leipzig' },
  { key: '红牛', target: 'RB Leipzig' },
  { key: '波尔图', target: 'Porto' },
  { key: '本菲卡', target: 'Benfica' },
  { key: '阿贾克斯', target: 'Ajax' },
  { key: '贾府', target: 'Ajax' },
  { key: '埃因霍温', target: 'PSV' },
  { key: '费耶诺德', target: 'Feyenoord' },
  { key: '加拉塔萨雷', target: 'Galatasaray' },
  { key: '费内巴切', target: 'Fenerbahce' }
];

interface McPositionEntry {
  key: string;
  text: string;
}

const POSITION_WORDS: McPositionEntry[] = [
  { key: 'gk', text: '门将 守门员 goalkeeper keeper gk' },
  { key: 'df', text: '后卫 防守 中后卫 边后卫 defender defence defense back' },
  { key: 'mf', text: '中场 组织 后腰 前腰 边前卫 midfielder midfield' },
  { key: 'fw', text: '前锋 攻击手 边锋 中锋 射手 forward attacker striker winger' }
];

const POSITION_NAME_ZH: Record<string, string> = {
  'Goalkeeper': '门将',
  'Defender': '后卫',
  'Midfielder': '中场',
  'Forward': '前锋',
  'Attacker': '前锋',
  'Centre-Back': '中后卫',
  'Center-Back': '中后卫',
  'Right-Back': '右后卫',
  'Left-Back': '左后卫',
  'Defensive Midfield': '后腰',
  'Central Midfield': '中场',
  'Attacking Midfield': '前腰',
  'Right Midfield': '右中场',
  'Left Midfield': '左中场',
  'Right Winger': '右边锋',
  'Left Winger': '左边锋',
  'Centre-Forward': '中锋',
  'Center-Forward': '中锋',
  'Second Striker': '影锋',
  'Sweeper': '清道夫'
};

interface McLeagueEntry {
  key: string;
  text: string;
}

const LEAGUE_WORDS: McLeagueEntry[] = [
  { key: 'laliga', text: '西甲 LaLiga la liga' },
  { key: 'epl', text: '英超 Premier League premier league' },
  { key: 'bundesliga', text: '德甲 Bundesliga' },
  { key: 'seriea', text: '意甲 Serie A' },
  { key: 'ligue1', text: '法甲 Ligue 1' },
  { key: 'eng2', text: '英冠 Championship EFL Championship' },
  { key: 'ucl', text: '欧冠 Champions League' }
];

let ALIAS_MAP: Map<string, string> | undefined = undefined;

function compactKey(text: string): string {
  return nameKey(text).split(' ').join('');
}

function hasCjk(text: string): boolean {
  for (let i = 0; i < text.length; i++) {
    const code = text.charCodeAt(i);
    if (code >= 0x3400 && code <= 0x9fff) {
      return true;
    }
  }
  return false;
}

function isAlphaWord(word: string): boolean {
  if (word.length === 0) {
    return false;
  }
  for (let i = 0; i < word.length; i++) {
    const c = word.charCodeAt(i);
    if (!((c >= 48 && c <= 57) || (c >= 97 && c <= 122) || (c >= 65 && c <= 90))) {
      return false;
    }
  }
  return true;
}

function aliasTable(): Map<string, string> {
  let map = ALIAS_MAP;
  if (map === undefined) {
    map = new Map<string, string>();
    for (let i = 0; i < SEARCH_ALIASES.length; i++) {
      const entry = SEARCH_ALIASES[i];
      const key = compactKey(entry.key);
      if (key.length > 0 && !map.has(key)) {
        map.set(key, entry.target);
      }
    }
    ALIAS_MAP = map;
  }
  return map;
}

export function aliasTargetFor(raw: string): string {
  const key = compactKey(raw);
  if (key.length === 0) {
    return '';
  }
  return aliasTable().get(key) ?? '';
}

export function hayHasTarget(hay: string, target: string): boolean {
  if (target.length === 0) {
    return false;
  }
  const parts = nameKey(target).split(' ');
  let count = 0;
  for (let i = 0; i < parts.length; i++) {
    if (parts[i].length > 0) {
      if (!hay.includes(parts[i])) {
        return false;
      }
      count++;
    }
  }
  return count > 0;
}

function editDistance(a: string, b: string, limit: number): number {
  const n = a.length;
  const m = b.length;
  if (Math.abs(n - m) > limit) {
    return limit + 1;
  }
  let prev: number[] = [];
  let prev2: number[] = [];
  for (let j = 0; j <= m; j++) {
    prev.push(j);
  }
  for (let i = 1; i <= n; i++) {
    const cur: number[] = [i];
    let rowMin = i;
    for (let j = 1; j <= m; j++) {
      const cost = a.charAt(i - 1) === b.charAt(j - 1) ? 0 : 1;
      let best = prev[j] + 1;
      const ins = cur[j - 1] + 1;
      if (ins < best) {
        best = ins;
      }
      const sub = prev[j - 1] + cost;
      if (sub < best) {
        best = sub;
      }
      if (i > 1 && j > 1 && a.charAt(i - 1) === b.charAt(j - 2)
        && a.charAt(i - 2) === b.charAt(j - 1)) {
        const trans = prev2[j - 2] + 1;
        if (trans < best) {
          best = trans;
        }
      }
      cur.push(best);
      if (best < rowMin) {
        rowMin = best;
      }
    }
    if (rowMin > limit) {
      return limit + 1;
    }
    prev2 = prev;
    prev = cur;
  }
  return prev[m];
}

function isSubsequence(short: string, long: string): boolean {
  let i = 0;
  for (let j = 0; j < long.length && i < short.length; j++) {
    if (long.charAt(j) === short.charAt(i)) {
      i++;
    }
  }
  return i === short.length;
}

function fuzzyPieceScore(token: string, hay: string): number {
  const words = hay.split(' ');
  const cjk = hasCjk(token);
  if (cjk) {
    const len = token.length;
    if (len < 3) {
      return 0;
    }
    const maxDist = len >= 6 ? 2 : 1;
    const first = token.charAt(0);
    for (let size = len - 1; size <= len + 1; size++) {
      if (size < 2) {
        continue;
      }
      for (let i = 0; i + size <= hay.length; i++) {
        const win = hay.substring(i, i + size);
        if (win.charAt(0) !== first) {
          continue;
        }
        if (!hasCjk(win)) {
          continue;
        }
        const d = editDistance(token, win, maxDist);
        if (d <= maxDist) {
          return 55 - d * 5;
        }
      }
    }
    return 0;
  }
  const first = token.charAt(0);
  const maxDist = token.length <= 6 ? 1 : 2;
  for (let i = 0; i < words.length; i++) {
    const word = words[i];
    if (word.length === 0 || word.charAt(0) !== first) {
      continue;
    }
    if (Math.abs(word.length - token.length) <= maxDist) {
      const d = editDistance(token, word, maxDist);
      if (d <= maxDist) {
        return 60 - d * 8;
      }
    }
  }
  if (token.length >= 3) {
    for (let i = 0; i < words.length; i++) {
      const word = words[i];
      if (word.length > token.length && word.length <= token.length * 4
        && word.charAt(0) === first && isSubsequence(token, word)) {
        return 45;
      }
    }
  }
  if (token.length >= 2 && token.length <= 4) {
    for (let i = 0; i + 1 < words.length; i++) {
      if (!isAlphaWord(words[i]) || !isAlphaWord(words[i + 1])) {
        continue;
      }
      let initials = words[i].charAt(0) + words[i + 1].charAt(0);
      if (i + 2 < words.length && isAlphaWord(words[i + 2])) {
        const triple = initials + words[i + 2].charAt(0);
        if (triple.toLowerCase() === token) {
          return 50;
        }
      }
      if (initials.toLowerCase() === token) {
        return 50;
      }
    }
  }
  return 0;
}

function tokenScore(token: string, hay: string, allowFuzzy: boolean): number {
  if (token.length === 0) {
    return 1;
  }
  if (hay.includes(token)) {
    const words = hay.split(' ');
    for (let i = 0; i < words.length; i++) {
      if (words[i] === token) {
        return 100;
      }
    }
    for (let i = 0; i < words.length; i++) {
      if (words[i].startsWith(token)) {
        return 85;
      }
    }
    return 70;
  }
  const target = aliasTargetFor(token);
  if (target.length > 0 && hayHasTarget(hay, target)) {
    return 85;
  }
  if (allowFuzzy) {
    return fuzzyPieceScore(token, hay);
  }
  return 0;
}

export function queryMatchScore(rawQuery: string, hay: string, allowFuzzy: boolean): number {
  const raw = rawQuery.trim();
  if (raw.length === 0) {
    return 1;
  }
  if (hay.length === 0) {
    return 0;
  }
  let score = 0;
  const wholeTarget = aliasTargetFor(raw);
  if (wholeTarget.length > 0 && hayHasTarget(hay, wholeTarget)) {
    score = 96;
  }
  const tokens = nameKey(raw).split(' ');
  let total = 0;
  let hits = 0;
  let tokenFail = false;
  for (let i = 0; i < tokens.length; i++) {
    const token = tokens[i];
    if (token.length === 0) {
      continue;
    }
    const tokenScoreValue = tokenScore(token, hay, allowFuzzy);
    if (tokenScoreValue === 0) {
      tokenFail = true;
      break;
    }
    total += tokenScoreValue;
    hits++;
  }
  if (!tokenFail && hits > 0) {
    const tokenAvg = total / hits;
    if (tokenAvg > score) {
      score = tokenAvg;
    }
  }
  return score;
}

export function positionSearchText(position: string, group: string, slot: string): string {
  const parts: string[] = [position, slot];
  const zh = POSITION_NAME_ZH[position];
  if (zh !== undefined) {
    parts.push(zh);
  }
  for (let i = 0; i < POSITION_WORDS.length; i++) {
    if (POSITION_WORDS[i].key === group) {
      parts.push(POSITION_WORDS[i].text);
    }
  }
  return parts.join(' ');
}

export function leagueSearchText(league: string): string {
  for (let i = 0; i < LEAGUE_WORDS.length; i++) {
    if (LEAGUE_WORDS[i].key === league) {
      return `${league} ${LEAGUE_WORDS[i].text}`;
    }
  }
  return league;
}

export function footSearchText(foot: string): string {
  if (foot === 'left') {
    return '左脚 left';
  }
  if (foot === 'right') {
    return '右脚 right';
  }
  if (foot === 'both') {
    return '双脚 both';
  }
  return foot;
}

export function jerseySearchText(jersey: string): string {
  if (jersey.length === 0) {
    return '';
  }
  return `${jersey} ${jersey}号 #${jersey}`;
}
