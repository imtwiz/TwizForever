-- TwizTranslate Japanese pack: English -> Japanese words (polite です/ます), tuned for WoW chat.
-- Nouns: english japanese counter (- = none, e.g. 5分). Verbs: dictionary form (手伝う); ichidan verbs are listed below.
-- Adjectives ending /na are na-adjectives (簡単な). Underscores become spaces. Fix lines in game: /tt add english = 日本語
local _, NS = ...
NS.PACKS = NS.PACKS or {}
local P = {}
NS.PACKS.ja = P

P.phrases = [[
kiss my ass = ふざけんな
don't be a pussy = ビビるな
do not be a pussy = ビビるな
stop being a pussy = ビビるのはやめろ
what the fuck = なんだよ
holy shit = マジかよ
oh shit = やばい
fuck you = くたばれ
fuck off = 失せろ
fuck this = もうどうでもいい
son of a bitch = この野郎
damn it = ちくしょう
shut up = 黙れ
stfu = 黙れ
bullshit = デタラメ
fuck = くそ
shit = くそ
piece of shit = クズ
go to hell = 地獄に落ちろ
thank you very much = 本当にありがとうございます
thank you so much = 本当にありがとう
thanks a lot = ありがとうございます
thank you = ありがとう
thanks = ありがとう
thx = ありがとう
ty = ありがとう
tyvm = ありがとうございます
tysm = 本当にありがとう
you are welcome = どういたしまして
no problem = 問題ないです
np = 大丈夫です
no worries = 気にしないで
hello = こんにちは
hi = こんにちは
hey = やあ
hiya = やあ
yo = よう
sup = 元気？
what is up = 元気？
good morning = おはようございます
good afternoon = こんにちは
good evening = こんばんは
good night = おやすみなさい
gn = おやすみ
bye = バイバイ
goodbye = さようなら
bye bye = バイバイ
see you later = また後で
see you = またね
see ya = またね
cya = またね
take care = 気をつけて
how are you = 元気ですか
how are you doing = 調子はどうですか
how is it going = 調子はどうですか
i am fine = 元気です
i am good = 元気です
i am ok = 大丈夫です
nice to meet you = はじめまして
welcome = ようこそ
welcome back = おかえりなさい
congrats = おめでとう
congratulations = おめでとうございます
grats = おめでとう
gz = おめでとう
gratz = おめでとう
happy birthday = 誕生日おめでとう
merry christmas = メリークリスマス
happy new year = あけましておめでとう
please = お願いします
pls = お願いします
plz = お願いします
sorry = すみません
sry = ごめん
i am sorry = ごめんなさい
my bad = ごめん、私のミスです
excuse me = すみません
yes = はい
yeah = うん
yep = うん
yup = うん
sure = いいですよ
of course = もちろん
ok = OK
okay = OK
k = OK
kk = OK
alright = わかりました
all right = わかりました
no = いいえ
nope = いや
nah = いや
maybe = たぶん
i think so = そう思います
i do not think so = そうは思いません
idk = わからない
i dunno = わからない
i see = なるほど
i understand = わかりました
i do not understand = わかりません
what = 何？
what do you mean = どういう意味ですか
never mind = 気にしないで
nvm = 気にしないで
good luck = 頑張って
gl = 頑張って
have fun = 楽しんで
good job = よくやった
gj = ナイス
well done = お見事
wp = ナイスプレイ
well played = ナイスプレイ
good game = いい試合でした
nice = いいね
cool = かっこいい
awesome = すごい
great = すばらしい
nice one = ナイス
lol = (笑)
lmao = www
haha = ははは
hahaha = ははは
omg = マジか
oh my god = なんてこった
wow = わあ
damn = くそ
wtf = は？
be right back = すぐ戻ります
brb = すぐ戻ります
back = ただいま
i am back = ただいま
bbl = また後で来ます
one sec = ちょっと待って
one second = ちょっと待って
1 sec = ちょっと待って
just a sec = ちょっと待ってください
just a moment = 少々お待ちください
one moment = 少々お待ちください
hold on = ちょっと待って
wait = 待って
wait for me = 待ってください
wait up = 待って
on my way = 今向かっています
omw = 向かってます
coming = 今行きます
i am coming = 今行きます
go go = ゴーゴー
come on = さあ
follow me = ついてきてください
come here = こっちに来て
over here = こっちです
over there = あそこです
right here = ここです
help = 助けて
i need help = 助けが必要です
anyone know = 誰か知っていますか
does anyone know = 誰か知っていますか
looking for group = パーティー募集中
looking for more = メンバー募集
lfg = PT探してます
lfm = メンバー募集
lf = 募集
lf1m = あと1人募集
lf2m = あと2人募集
lf3m = あと3人募集
lf4m = あと4人募集
lf tank = タンク募集
lf healer = ヒーラー募集
lf dps = DPS募集
wtb = 買います
wts = 売ります
wtt = 交換希望
how much = いくらですか
how much is it = いくらですか
how much for = いくら
how much do you want = いくら欲しいですか
too expensive = 高すぎます
deal = 取引成立
invite = 招待
inv = 招待
inv pls = 招待お願いします
invite me = 招待してください
invite please = 招待お願いします
can i get an invite = 招待してもらえますか
want to group = 組みませんか
wanna group = 組まない？
anyone want to group = 誰か組みませんか
anyone wanna group = 誰か組まない？
anyone want to join = 誰か参加しませんか
want to join = 参加しませんか
group up = パーティー組もう
need heals = 回復お願い
heal me = 回復してください
heals please = 回復お願いします
i am out of mana = MPがありません
out of mana = MP切れ
oom = MP切れ
low mana = MPが少ない
low health = HPが少ない
drinking = 飲んでます
i am drinking = 飲んでいます
afk = 離席
i am afk = 離席中です
going afk = 離席します
ready = 準備OK
are you ready = 準備はいいですか
i am ready = 準備できました
everyone ready = みんな準備いい？
r = OK
rdy = 準備OK
pull = 釣って
pulling = 釣ります
dont pull = 釣らないで
dont pull yet = まだ釣らないで
do not pull yet = まだ釣らないでください
all day = 一日中
help me please = 手伝ってください
do not pull = 釣らないでください
stop = 止まって
run = 逃げて
run away = 逃げて
watch out = 気をつけて
careful = 気をつけて
be careful = 気をつけてください
behind you = 後ろ！
on me = 私のところへ
kill it = 倒して
need rez = 蘇生お願い
rez please = 蘇生お願いします
rez me = 蘇生してください
res me = 蘇生してください
thanks for the rez = 蘇生ありがとう
thanks for the group = パーティーありがとう
thanks for the invite = 招待ありがとう
thanks for the buff = バフありがとう
thanks for the help = 手伝ってくれてありがとう
ty for group = PTありがとう
ty for the group = PTありがとう
summon please = 召喚お願いします
can i get a summon = 召喚してもらえますか
where are you = どこにいますか
what level are you = レベルはいくつですか
what class are you = クラスは何ですか
what is your name = お名前は何ですか
where are you from = 出身はどこですか
do you speak english = 英語を話せますか
do you speak japanese = 日本語を話せますか
i speak english = 英語を話します
i do not speak japanese = 日本語は話せません
my japanese is bad = 日本語が下手です
i am using a translator = 翻訳ツールを使っています
sorry for my japanese = 日本語が下手ですみません
right now = 今すぐ
later = 後で
see you tomorrow = また明日
gtg = もう行かなきゃ
got to go = もう行かなきゃ
i have to go = もう行かなければなりません
i gotta go = もう行かなきゃ
going to bed = もう寝ます
i am going to bed = もう寝ます
don't worry = 心配しないで
do not worry = 心配しないでください
whisper me = Wisしてください
msg me = メッセージください
message me = メッセージください
add me = フレンド追加してください
gg = GG
ez = 楽勝
for sure = 間違いない
no way = まさか
not yet = まだです
not now = 今はダメです
me too = 私も
me neither = 私も
same = 同じく
good idea = いい考えですね
sounds good = いいですね
that is fine = 大丈夫です
it is fine = 大丈夫です
it is ok = 大丈夫です
that is ok = 大丈夫です
i agree = 賛成です
ding = レベルアップ！
level up = レベルアップ
leveling = レベル上げ
what quest = どのクエスト
which quest = どのクエスト
need = ニード
greed = グリード
roll = ロール
first aid = 応急手当
hearthstone = ハース
for free = 無料で
free = 無料
from here = ここから
]]

P.nouns = [[
loot 戦利品 個
dick ちんこ 本
cock ちんこ 本
ass ケツ -
butt お尻 -
asshole クソ野郎 人
cunt まんこ -
pussy まんこ -
bitch ビッチ 人
whore 売女 人
bastard 野郎 人
motherfucker クソ野郎 人
dumbass バカ 人
shithead クズ 人
shit クソ -
sword 剣 本
axe 斧 本
mace メイス 本
dagger 短剣 本
staff 杖 本
bow 弓 本
gun 銃 丁
wand ワンド 本
shield 盾 個
weapon 武器 個
armor 鎧 個
armour 鎧 個
helm 兜 個
helmet 兜 個
gloves 手袋 組
boots ブーツ 足
ring 指輪 個
necklace ネックレス 個
cloak マント 枚
belt ベルト 本
bag バッグ 個
item アイテム 個
gear 装備 個
set セット 個
potion ポーション 個
food 食べ物 個
water 水 個
drink 飲み物 個
bread パン 個
meat 肉 個
fish 魚 匹
cloth 布 枚
leather 革 枚
ore 鉱石 個
bar インゴット 個
herb ハーブ 個
stone 石 個
gem 宝石 個
recipe レシピ 個
pattern パターン 個
scroll 巻物 個
book 本 冊
key 鍵 個
chest 宝箱 個
box 箱 個
mailbox ポスト 個
auction_house オークションハウス -
flight_master フライトマスター 人
money お金 -
gold ゴールド -
silver シルバー -
copper カッパー -
price 値段 -
cost 費用 -
mount マウント 体
horse 馬 頭
wolf 狼 匹
pet ペット 匹
bird 鳥 羽
bear 熊 頭
cat 猫 匹
dog 犬 匹
spider 蜘蛛 匹
boar イノシシ 匹
dragon ドラゴン 体
mob モブ 体
monster モンスター 体
enemy 敵 体
boss ボス 体
elite エリート 体
player プレイヤー 人
people 人たち 人
person 人 人
friend 友達 人
guy 人 人
guys みんな 人
man 男 人
woman 女 人
kid 子供 人
child 子供 人
group パーティー 個
party パーティー 個
raid レイド 個
guild ギルド 個
team チーム 個
member メンバー 人
leader リーダー 人
officer オフィサー 人
tank タンク 人
healer ヒーラー 人
heal 回復 -
heals 回復 -
dps DPS 人
damage ダメージ -
caster キャスター 人
class クラス 個
race 種族 個
level レベル -
xp 経験値 -
experience 経験値 -
talent タレント 個
skill スキル 個
spell 呪文 個
ability アビリティ 個
buff バフ 個
debuff デバフ 個
mana MP -
health HP -
hp HP -
rage 怒り -
energy エネルギー -
aggro ヘイト -
threat ヘイト -
quest クエスト 個
mission ミッション 個
reward 報酬 個
drop ドロップ 個
dungeon ダンジョン 個
instance インスタンス 個
zone ゾーン 個
area エリア 個
map 地図 枚
place 場所 か所
road 道 本
way 道 本
path 小道 本
city 街 個
town 町 個
village 村 個
camp キャンプ 個
cave 洞窟 個
mine 鉱山 個
forest 森 個
mountain 山 個
lake 湖 個
river 川 本
sea 海 個
island 島 個
tower 塔 個
castle 城 個
house 家 軒
home 家 軒
door ドア 個
bridge 橋 本
entrance 入口 個
exit 出口 個
north 北 -
south 南 -
east 東 -
west 西 -
left 左 -
right 右 -
side 側 -
middle 真ん中 -
end 終わり -
start 始まり -
world 世界 -
server サーバー 個
realm レルム 個
game ゲーム 個
chat チャット -
channel チャンネル 個
message メッセージ 通
mail メール 通
whisper Wis 通
name 名前 個
time 時間 -
hour 時間 -
minute 分 -
second 秒 -
moment 瞬間 -
day 日 -
night 夜 -
morning 朝 -
week 週間 -
weekend 週末 -
year 年 -
thing もの 個
stuff もの -
problem 問題 個
question 質問 個
answer 答え 個
idea アイデア 個
help 助け -
luck 運 -
fun 楽しみ -
job 仕事 個
work 仕事 個
trade 取引 -
profession 職業 個
alchemy 錬金術 -
blacksmithing 鍛冶 -
enchanting エンチャント -
engineering 工学 -
herbalism 薬草学 -
mining 採掘 -
skinning 皮はぎ -
tailoring 裁縫 -
leatherworking 革細工 -
cooking 料理 -
fishing 釣り -
enchant エンチャント 個
warrior ウォリアー 人
mage メイジ 人
priest プリースト 人
rogue ローグ 人
hunter ハンター 人
warlock ウォーロック 人
druid ドルイド 人
paladin パラディン 人
shaman シャーマン 人
human 人間 人
dwarf ドワーフ 人
gnome ノーム 人
elf エルフ 人
orc オーク 人
troll トロール 人
undead アンデッド 人
tauren タウレン 人
alliance アライアンス -
horde ホード -
battleground 戦場 個
pvp PvP -
corpse 死体 体
body 体 -
ghost 幽霊 体
spirit 魂 -
death 死 -
life 命 -
fight 戦い -
battle 戦闘 -
attack 攻撃 -
wipe 全滅 -
war 戦争 -
flight フライト 便
boat 船 隻
ship 船 隻
zeppelin 飛行船 隻
tram トラム 両
portal ポータル 個
summon 召喚 -
rez 蘇生 -
res 蘇生 -
invite 招待 -
inv 招待 -
trainer トレーナー 人
vendor 商人 人
merchant 商人 人
bank 銀行 -
banker 銀行員 人
inn 宿屋 軒
tavern 酒場 軒
hearth ハース -
graveyard 墓地 個
repair 修理 -
repairs 修理 -
mats 素材 -
material 素材 個
materials 素材 -
tip チップ -
discount 割引 -
offer オファー 個
deal 取引 -
stack スタック 個
bid 入札 -
auction オークション 個
language 言語 個
english 英語 -
japanese 日本語 -
spanish スペイン語 -
translator 翻訳ツール 個
computer パソコン 台
lag ラグ -
bug バグ 個
addon アドオン 個
keyboard キーボード 個
mouse マウス 個
screen 画面 個
sound 音 -
music 音楽 -
family 家族 -
brother 兄弟 人
sister 姉妹 人
wife 妻 人
husband 夫 人
mom お母さん 人
dad お父さん 人
baby 赤ちゃん 人
girl 女の子 人
boy 男の子 人
dude お前 人
mate 仲間 人
bro 兄弟 人
king 王 人
queen 女王 人
heart 心 -
head 頭 -
hand 手 -
eye 目 -
face 顔 -
foot 足 -
blood 血 -
fire 火 -
frost 冷気 -
ice 氷 -
shadow 影 -
nature 自然 -
arcane 秘術 -
poison 毒 -
light 光 -
sun 太陽 -
moon 月 -
star 星 個
rain 雨 -
snow 雪 -
wind 風 -
earth 大地 -
tree 木 本
flower 花 本
wood 木材 個
iron 鉄 -
steel 鋼鉄 -
silk 絹 枚
wool 羊毛 枚
linen リネン 枚
runecloth ルーン布 枚
bandage 包帯 個
arrow 矢 本
bullet 弾 発
ammo 弾薬 -
quiver 矢筒 個
totem トーテム 個
form フォーム 個
stealth ステルス -
trap 罠 個
sheep 羊 匹
number 番号 個
reason 理由 個
chance チャンス 回
fault せい -
story 話 個
kind 種類 個
]]

P.adjs = [[
fucking クソ
freaking クソ
good いい
bad 悪い
great すごい
big 大きい
large 大きい
huge 巨大/na
small 小さい
little 小さい
long 長い
short 短い
tall 高い
high 高い
low 低い
new 新しい
old 古い
young 若い
first 最初/no
second 二番目/no
third 三番目/no
last 最後/no
next 次/no
other 他/no
another 別/no
same 同じ
only 唯一/no
few 少ない
many 多く/no
much たくさん/no
more もっと/no
less 少ない
enough 十分/na
all 全部/no
every 毎
each 各
some いくつか/no
several いくつか/no
whole 全部/no
full いっぱい/na
empty 空/no
easy 簡単/na
hard 難しい
difficult 難しい
simple 簡単/na
fast 速い
quick 速い
slow 遅い
strong 強い
weak 弱い
tough 手強い
rich 金持ち/no
poor 貧乏/na
cheap 安い
expensive 高い
free 無料/no
nice いい
pretty きれい/na
beautiful 美しい
ugly 醜い
happy 嬉しい
sad 悲しい
angry 怒っている
funny 面白い
crazy おかしい
stupid バカ/na
smart 賢い
cool かっこいい
awesome すごい
amazing すごい
best 最高/no
better もっといい
worst 最悪/no
worse もっと悪い
right 正しい
wrong 間違った
correct 正しい
true 本当/no
real 本物/no
important 大事/na
possible 可能/na
impossible 無理/na
ready 準備できた
busy 忙しい
tired 疲れた
sleepy 眠い
hungry お腹すいた
sick 病気/no
dead 死んだ
alive 生きている
lost 迷子/no
safe 安全/na
sure 確か/na
dangerous 危ない
open 開いている
closed 閉まっている
done 終わった
finished 終わった
broken 壊れた
hot 熱い
cold 寒い
warm 暖かい
dark 暗い
bright 明るい
black 黒い
white 白い
red 赤い
blue 青い
green 緑/no
yellow 黄色い
purple 紫/no
orange オレンジ/no
grey 灰色/no
gray 灰色/no
brown 茶色/no
pink ピンク/no
epic エピック/no
rare レア/no
uncommon アンコモン/no
common 普通/no
legendary レジェンダリー/no
magic 魔法/no
magical 魔法/no
elite エリート/no
hostile 敵対的/na
friendly 友好的/na
neutral 中立/no
evil 邪悪/na
holy 聖/na
quiet 静か/na
loud うるさい
fun 楽しい
boring つまらない
interesting 面白い
weird 変/na
strange 変/na
normal 普通/no
special 特別/na
different 違う
favorite お気に入り/no
heavy 重い
light 軽い
japanese 日本/no
english 英語/no
online オンライン/no
offline オフライン/no
welcome ようこそ/no
glad 嬉しい
late 遅い
early 早い
worried 心配/na
scared 怖い
confused 混乱した
bored 退屈/na
drunk 酔った
]]

P.verbs = [[
kiss キスする
be いる
have 持っている
do する
go 行く
get 手に入れる
make 作る
say 言う
tell 言う
come 来る
see 見る
look 見る
watch 見る
know 知っている
think 思う
believe 信じる
take 取る
give あげる
find 見つける
want 欲しい
need 必要
like 好き
love 大好き
hate 嫌い
use 使う
try やってみる
help 手伝う
kill 倒す
die 死ぬ
fight 戦う
attack 攻撃する
hit 叩く
heal 回復する
tank タンクする
pull 釣る
wait 待つ
follow ついていく
lead リードする
run 走る
walk 歩く
fly 飛ぶ
ride 乗る
jump ジャンプする
swim 泳ぐ
fall 落ちる
stay 残る
leave 出る
quit やめる
start 始める
begin 始める
stop 止める
finish 終わらせる
end 終わらせる
continue 続ける
keep 取っておく
play 遊ぶ
win 勝つ
lose 負ける
buy 買う
sell 売る
pay 払う
trade 交換する
cost かかる
spend 使う
send 送る
mail 送る
bring 持ってくる
carry 運ぶ
put 置く
open 開ける
close 閉める
craft 作る
build 建てる
cook 料理する
eat 食べる
drink 飲む
sleep 寝る
rest 休む
learn 学ぶ
teach 教える
train 訓練する
read 読む
write 書く
speak 話す
talk 話す
ask 聞く
answer 答える
call 呼ぶ
hear 聞く
listen 聞く
understand 分かる
remember 覚える
forget 忘れる
mean 意味する
show 見せる
explain 説明する
change 変える
move 動く
check 確認する
search 探す
look_for 探す
wait_for 待つ
look_at 見る
pick_up 拾う
turn_in 報告する
hand_in 報告する
log_out ログアウトする
log_off ログアウトする
come_back 戻る
go_back 戻る
hunt 狩る
farm ファームする
grind 稼ぐ
loot ルートする
roll ロールする
pass パスする
invite 招待する
join 参加する
group 組む
kick キックする
accept 受ける
decline 断る
share 共有する
summon 召喚する
rez 蘇生する
res 蘇生する
revive 蘇生する
resurrect 蘇生する
port ポートする
teleport テレポートする
cast 唱える
buff バフする
stun スタンする
interrupt 中断する
taunt タウントする
mark マークする
target ターゲットする
focus 集中する
protect 守る
save 助ける
miss 外す
fail 失敗する
break 壊す
fix 直す
repair 修理する
equip 装備する
wear 着る
enchant エンチャントする
mine 掘る
skin 皮をはぐ
fish 釣る
gather 集める
collect 集める
pick 選ぶ
drop 落とす
grab つかむ
catch 捕まえる
throw 投げる
shoot 撃つ
steal 盗む
hide 隠れる
clear クリアする
wipe 全滅する
reset リセットする
return 戻る
arrive 着く
reach 着く
enter 入る
exit 出る
travel 旅する
explore 探検する
visit 訪ねる
live 住む
work 働く
happen 起こる
seem 見える
feel 感じる
hope 願う
wish 願う
care 気にする
worry 心配する
agree 賛成する
let させる
allow 許す
lend 貸す
borrow 借りる
owe 借りがある
count 数える
add 追加する
remove 外す
choose 選ぶ
prefer 好む
guess 推測する
laugh 笑う
cry 泣く
smile 笑う
dance 踊る
sing 歌う
offer 提供する
promise 約束する
thank 感謝する
bother 邪魔する
report 通報する
ignore 無視する
block ブロックする
type 打つ
translate 翻訳する
whisper Wisする
message メッセージする
level レベル上げする
]]

-- ichidan (る drops) verbs used above
P.ichidan = [[
持っている 知っている ている
いる 見る 着る 寝る 起きる 信じる 食べる あげる 見つける 手に入れる 落ちる 始める 止める 続ける 負ける 開ける 閉める
建てる 教える 答える 覚える 忘れる 見せる 変える 受ける 集める 投げる 捕まえる 隠れる 見える 感じる させる 借りる
数える 終わらせる 逃げる 決める 出る 入れる 片付ける 捨てる 調べる 比べる 着替える 浴びる 考える 伝える
]]

P.words = [[
this これ
ever 今まで
and と
or か
but でも
because から
so だから
if なら
then それから
than より
when 時
where どこ
why なぜ
how どう
who 誰
which どれ
what 何
with と
without なしで
for に
from から
of の
in で
on に
at で
into に
to に
about について
around の周り
near の近く
by で
through を通って
over の上
under の下
above の上
below の下
behind の後ろ
before の前
after の後
between の間
against と
during の間
until まで
till まで
since から
like みたいに
as として
also も
too も
very とても
really 本当に
just ただ
only だけ
still まだ
already もう
yet まだ
again また
always いつも
never 一度も
sometimes 時々
often よく
usually 普段
now 今
soon すぐ
later 後で
today 今日
tonight 今夜
tomorrow 明日
yesterday 昨日
here ここ
there そこ
everywhere どこでも
somewhere どこか
up 上
down 下
back 戻って
away 離れて
together 一緒に
alone 一人で
almost ほとんど
maybe たぶん
probably たぶん
actually 実は
exactly ちょうど
even さえ
well よく
fast 速く
quickly 早く
slowly ゆっくり
first まず
more もっと
less より少なく
much たくさん
lot たくさん
little 少し
all 全部
everything 全部
nothing 何も
something 何か
anything 何か
everyone みんな
everybody みんな
somebody 誰か
someone 誰か
anybody 誰か
anyone 誰か
nobody 誰も
none 何も
please お願いします
yes はい
no いいえ
not ない
ok OK
okay OK
hello こんにちは
hi こんにちは
thanks ありがとう
sorry すみません
once 一回
twice 二回
one 一つ
two 二つ
three 三つ
four 四つ
five 五つ
six 六つ
seven 七つ
eight 八つ
nine 九つ
ten 十
twenty 二十
hundred 百
thousand 千
asap できるだけ早く
btw ところで
ofc もちろん
though けど
although けど
while 間
instead 代わりに
anyway とにかく
]]

P.irregular = {}

-- Japanese chat -> English (checked before anything else)
P.rev = [[
くそ = shit
クソ = shit
くそっ = damn
ちくしょう = damn it
畜生 = damn it
死ね = die
しね = die
うざい = annoying
うぜえ = annoying
黙れ = shut up
バカ = idiot
ばか = idiot
アホ = moron
クズ = scum
野郎 = bastard
くたばれ = fuck you
ふざけるな = fuck off
ふざけんな = fuck off
こんにちは = hello
こんばんは = good evening
おはよう = good morning
おはようございます = good morning
おやすみ = good night
おやすみなさい = good night
ありがとう = thanks
ありがとうございます = thank you
どうも = thanks
すみません = sorry / excuse me
ごめん = sorry
ごめんなさい = sorry
はい = yes
うん = yeah
いいえ = no
いや = no
お願いします = please
よろしく = nice to meet you
よろしくお願いします = nice to meet you
大丈夫 = OK
大丈夫です = it's OK
わかりました = got it
分かりました = got it
わかりません = I don't understand
わからない = don't know
知らない = don't know
お疲れ様 = good work
お疲れ様です = good work
お疲れ = good work
乙 = gg / good work
おつ = gg
ナイス = nice
すごい = amazing
頑張って = good luck
またね = see you
じゃあね = see ya
バイバイ = bye
ただいま = I'm back
おかえり = welcome back
ちょっと待って = wait a sec
待って = wait
行こう = let's go
行きましょう = let's go
助けて = help
手伝って = help me
募集 = looking for
募集中 = recruiting
草 = lol
笑 = lol
w = lol
ww = lol
www = lol
は =
が =
を =
に = to
で = at
の = 's
と = and
か = ?
から = from
まで = until
も = also
です = is
でした = was
ですか = ?
ます =
ません = not
私 = I
僕 = I
俺 = I
あなた = you
彼 = he
彼女 = she
私たち = we
みんな = everyone
これ = this
それ = that
どこ = where
何 = what
誰 = who
なぜ = why
どう = how
いくら = how much
今 = now
ここ = here
そこ = there
]]
