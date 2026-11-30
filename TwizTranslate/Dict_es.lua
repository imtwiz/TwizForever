-- TwizTranslate Spanish pack: English <-> Spanish, tuned for WoW chat.
-- Plain text tables so they're easy to grow. Underscores in Spanish become spaces.
-- Add your own fixes in game with  /tt add english words = palabras en español
local _, NS = ...
NS.PACKS = NS.PACKS or {}
local P = {}
NS.PACKS.es = P

-- Whole phrases, matched first (longest wins). english = spanish
P.phrases = [[
kiss my ass = bésame el culo
don't be a pussy = no seas marica
do not be a pussy = no seas marica
stop being a pussy = deja de ser marica
what the fuck = qué carajo
holy shit = puta madre
oh shit = oh mierda
fuck you = vete a la mierda
fuck off = lárgate a la mierda
fuck this = a la mierda con esto
son of a bitch = hijo de puta
damn it = maldita sea
shut up = cállate
stfu = cállate la boca
bullshit = pura mierda
fuck = carajo
shit = mierda
piece of shit = pedazo de mierda
go to hell = vete al diablo
thank you very much = muchas gracias
thank you so much = muchas gracias
thanks a lot = muchas gracias
thank you = gracias
thanks = gracias
thx = gracias
ty = gracias
tyvm = muchas gracias
tysm = muchas gracias
you are welcome = de nada
no problem = no hay problema
np = de nada
no worries = tranquilo
hello = hola
hi = hola
hey = hola
hiya = hola
yo = hola
sup = qué tal
what is up = qué tal
good morning = buenos días
good afternoon = buenas tardes
good evening = buenas noches
good night = buenas noches
gn = buenas noches
bye = adiós
goodbye = adiós
bye bye = adiós
see you later = hasta luego
see you = nos vemos
see ya = nos vemos
cya = nos vemos
take care = cuídate
how are you = cómo estás
how are you doing = cómo estás
how is it going = qué tal
how are things = qué tal
i am fine = estoy bien
i am good = estoy bien
i am ok = estoy bien
nice to meet you = mucho gusto
welcome = bienvenido
welcome back = bienvenido de nuevo
congrats = felicidades
congratulations = felicidades
grats = felicidades
gz = felicidades
gratz = felicidades
happy birthday = feliz cumpleaños
merry christmas = feliz navidad
happy new year = feliz año nuevo
please = por favor
pls = por favor
plz = por favor
sorry = perdón
sry = perdón
i am sorry = lo siento
my bad = culpa mía
excuse me = disculpa
yes = sí
yeah = sí
yep = sí
yup = sí
ya = sí
sure = claro
of course = claro
ok = vale
okay = vale
k = vale
kk = vale
alright = vale
all right = vale
no = no
nope = no
nah = no
maybe = quizás
i think so = creo que sí
i do not think so = creo que no
i do not know = no sé
idk = no sé
i dunno = no sé
i know = lo sé
i see = ya veo
i understand = entiendo
i do not understand = no entiendo
what = qué
what do you mean = qué quieres decir
never mind = olvídalo
nvm = olvídalo
good luck = buena suerte
gl = suerte
have fun = diviértete
good job = buen trabajo
gj = buen trabajo
well done = bien hecho
wp = bien jugado
well played = bien jugado
good game = buena partida
nice = genial
cool = genial
awesome = genial
great = genial
nice one = bien hecho
lol = jaja
lmao = jajaja
haha = jaja
hahaha = jajaja
omg = dios mío
oh my god = dios mío
wow = guau
damn = maldición
wtf = qué demonios
be right back = ahora vuelvo
brb = ahora vuelvo
back = ya volví
i am back = ya volví
bbl = vuelvo más tarde
one sec = un segundo
one second = un segundo
1 sec = un segundo
just a sec = un segundo
just a moment = un momento
one moment = un momento
hold on = espera
wait = espera
wait for me = espérame
wait up = espérame
on my way = voy de camino
omw = voy de camino
coming = ya voy
i am coming = ya voy
let us go = vamos
lets go = vamos
let's go = vamos
go go = vamos vamos
come on = vamos
follow me = sígueme
come here = ven aquí
over here = por aquí
over there = por allí
right here = aquí mismo
help = ayuda
help me = ayúdame
help me please = ayúdame por favor
i need help = necesito ayuda
can you help me = puedes ayudarme
can someone help me = alguien puede ayudarme
can anyone help me = alguien puede ayudarme
anyone = alguien
someone = alguien
anyone know = alguien sabe
does anyone know = alguien sabe
looking for group = busco grupo
looking for more = buscamos más
looking for = busco
lfg = busco grupo
lfm = buscamos más
lf = busco
lf1m = buscamos 1 más
lf2m = buscamos 2 más
lf3m = buscamos 3 más
lf4m = buscamos 4 más
wtb = compro
wts = vendo
wtt = cambio
how much = cuánto
how much is it = cuánto cuesta
how much for = cuánto por
how much do you want = cuánto quieres
too expensive = demasiado caro
deal = trato hecho
invite = invita
inv = invita
inv pls = invítame por favor
invite me = invítame
invite please = invítame por favor
can i join = puedo unirme
can i get an invite = me invitas
want to group = quieres agruparte
anyone want to group = alguien quiere agruparse
anyone wanna group = alguien quiere agruparse
anyone want to join = alguien quiere unirse
anyone want to duo = alguien quiere hacer dúo
lf tank = busco tanque
lf healer = busco healer
lf dps = busco dps
i am level = soy nivel
wanna group = quieres agruparte
want to join = quieres unirte
want to duo = quieres hacer dúo
group up = agrupémonos
need heals = necesito curas
heal me = cúrame
heals please = curas por favor
i am out of mana = estoy sin maná
out of mana = sin maná
oom = sin maná
low mana = poco maná
low health = poca vida
drinking = bebiendo
i am drinking = estoy bebiendo
afk = ausente
i am afk = estoy ausente
going afk = me voy ausente
ready = listo
are you ready = estás listo
i am ready = estoy listo
everyone ready = todos listos
r = listo
rdy = listo
ready check = comprobación de listos
pull = tira
pulling = tirando
dont pull = no tires
do not pull = no tires
stop = para
run = corre
run away = huye
watch out = cuidado
careful = cuidado
be careful = ten cuidado
behind you = detrás de ti
on me = sobre mí
on you = sobre ti
kill it = mátalo
focus = foco
assist me = ayúdame
need rez = necesito resurrección
rez please = resucítame por favor
rez me = resucítame
res me = resucítame
can you rez me = puedes resucitarme
thanks for the rez = gracias por la resurrección
thanks for the group = gracias por el grupo
thanks for the invite = gracias por la invitación
thanks for the buff = gracias por el buff
thanks for the help = gracias por la ayuda
ty for group = gracias por el grupo
ty for the group = gracias por el grupo
ty for inv = gracias por invitar
summon please = invocación por favor
can i get a summon = me invocas
where are you = dónde estás
where is = dónde está
where are = dónde están
where can i find = dónde puedo encontrar
where do i find = dónde encuentro
how do i get to = cómo llego a
how do i = cómo puedo
how do you = cómo se
what level are you = qué nivel eres
what level = qué nivel
what class are you = qué clase eres
what is your name = cómo te llamas
my name is = me llamo
i am from = soy de
where are you from = de dónde eres
do you speak english = hablas inglés
do you speak spanish = hablas español
i speak english = hablo inglés
i do not speak spanish = no hablo español
my spanish is bad = mi español es malo
i am using a translator = estoy usando un traductor
this is a translator = esto es un traductor
sorry for my spanish = perdón por mi español
what time is it = qué hora es
right now = ahora mismo
later = luego
see you tomorrow = hasta mañana
gtg = me tengo que ir
got to go = me tengo que ir
i have to go = me tengo que ir
i gotta go = me tengo que ir
i must go = me tengo que ir
going to bed = me voy a dormir
i am going to bed = me voy a dormir
i am off to bed = me voy a dormir
don't worry = no te preocupes
do not worry = no te preocupes
whisper me = susúrrame
msg me = mándame un mensaje
message me = mándame un mensaje
add me = agrégame
gg = gg
ez = fácil
for sure = seguro
no way = de ninguna manera
not yet = todavía no
not now = ahora no
me too = yo también
me neither = yo tampoco
same = igual
same here = yo igual
good idea = buena idea
sounds good = suena bien
that is fine = está bien
it is fine = está bien
it is ok = está bien
that is ok = está bien
i agree = estoy de acuerdo
leveling = subiendo de nivel
level up = subir de nivel
ding = subí de nivel
i dinged = subí de nivel
quest = misión
quests = misiones
what quest = qué misión
which quest = qué misión
loot = botín
greed = codicia
roll = tira dados
master loot = maestro despojador
free for all = libre para todos
first aid = primeros auxilios
hearthstone = piedra de hogar
flight path = ruta de vuelo
flight master = maestro de vuelo
auction house = casa de subastas
ah = subasta
the ah = la subasta
mailbox = buzón
inn = posada
innkeeper = posadero
bank = banco
vendor = vendedor
trainer = instructor
class trainer = instructor de clase
graveyard = cementerio
spirit healer = ángel de la resurrección
corpse run = carrera del cadáver
level 60 = nivel 60
max level = nivel máximo
at the entrance = en la entrada
at the summoning stone = en la piedra de encuentro
summoning stone = piedra de encuentro
meeting stone = piedra de encuentro
anyone selling = alguien vende
anyone have = alguien tiene
does anyone have = alguien tiene
can you make = puedes hacer
can you craft = puedes fabricar
can you open = puedes abrir
can you trade = puedes comerciar
open trade = abre comercio
trade me = comercia conmigo
tip = propina
for free = gratis
free = gratis
your mats = tus materiales
my mats = mis materiales
mats = materiales
]]

-- Nouns: english spanish gender [plural]. Plurals made automatically unless given.
P.nouns = [[
loot botín m
dick verga f
cock verga f
ass culo m
butt culo m
asshole pendejo m
cunt coño m
pussy panocha f
bitch perra f
whore puta f
bastard cabrón m
motherfucker hijo_de_puta m
dumbass idiota m
shithead pendejo m
shit mierda f
sword espada f
axe hacha f
mace maza f
dagger daga f
staff bastón m
bow arco m
gun arma_de_fuego f
wand varita f
shield escudo m
weapon arma f
armor armadura f
armour armadura f
helm casco m
helmet casco m
gloves guantes m guantes
boots botas f botas
ring anillo m
necklace collar m
cloak capa f
belt cinturón m
bag bolsa f
bags bolsas f bolsas
item objeto m
items objetos m objetos
gear equipo m
set conjunto m
potion poción f
food comida f
water agua f
drink bebida f
bread pan m
meat carne f
fish pez m
cloth tela f
leather cuero m
ore mineral m
bar barra f
herb hierba f
herbs hierbas f hierbas
stone piedra f
gem gema f
recipe receta f
pattern patrón m
scroll pergamino m
book libro m
key llave f
chest cofre m
box caja f
mailbox buzón m
auction_house casa_de_subastas f
flight_master maestro_de_vuelo m
money dinero m
gold oro m oro
silver plata f plata
copper cobre m cobre
price precio m
cost coste m
mount montura f
horse caballo m
wolf lobo m
pet mascota f
bird pájaro m
bear oso m
cat gato m
dog perro m
spider araña f
boar jabalí m
dragon dragón m
mob bicho m
mobs bichos m bichos
monster monstruo m
enemy enemigo m
boss jefe m
elite élite m
rare raro m
player jugador m
people gente f gente
person persona f
friend amigo m
guy tipo m
guys chicos m chicos
man hombre m
men hombres m hombres
woman mujer f
women mujeres f mujeres
kid niño m
child niño m
children niños m niños
group grupo m
party grupo m
raid banda f
guild hermandad f
team equipo m
member miembro m
leader líder m
officer oficial m
tank tanque m
healer healer m
heal cura f
heals curas f curas
healing sanación f
dps dps m dps
damage daño m
caster lanzador m
melee cuerpo_a_cuerpo m
class clase f
race raza f
level nivel m
xp experiencia f
experience experiencia f
talent talento m
skill habilidad f
spell hechizo m
ability habilidad f
buff buff m
debuff debuff m
mana maná m
health vida f
hp vida f
rage ira f
energy energía f
aggro aggro m
threat amenaza f
quest misión f
mission misión f
reward recompensa f
drop botín m
dungeon mazmorra f
instance instancia f
zone zona f
area zona f
map mapa m
place sitio m
road camino m
way camino m
path camino m
city ciudad f
town pueblo m
village aldea f
camp campamento m
cave cueva f
mine mina f
forest bosque m
mountain montaña f
lake lago m
river río m
sea mar m
island isla f
tower torre f
castle castillo m
house casa f
home casa f
door puerta f
bridge puente m
entrance entrada f
exit salida f
inside interior m
outside exterior m
north norte m
south sur m
east este m
west oeste m
top parte_de_arriba f
bottom fondo m
left izquierda f
right derecha f
side lado m
middle medio m
end final m
start inicio m
world mundo m
server servidor m
realm reino m
game juego m
chat chat m
channel canal m
message mensaje m
mail correo m
whisper susurro m
name nombre m
time tiempo m
hour hora f
minute minuto m
second segundo m
moment momento m
day día m
night noche f
morning mañana f
week semana f
today hoy m
tomorrow mañana f
yesterday ayer m
weekend fin_de_semana m
year año m
thing cosa f
stuff cosas f cosas
problem problema m
question pregunta f
answer respuesta f
idea idea f
help ayuda f
luck suerte f
fun diversión f
job trabajo m
work trabajo m
trade comercio m
profession profesión f
alchemy alquimia f
blacksmithing herrería f
enchanting encantamiento m
engineering ingeniería f
herbalism herboristería f
mining minería f
skinning desuello m
tailoring sastrería f
leatherworking peletería f
cooking cocina f
fishing pesca f
enchant encantamiento m
warrior guerrero m
mage mago m
priest sacerdote m
rogue pícaro m
hunter cazador m
warlock brujo m
druid druida m
paladin paladín m
shaman chamán m
human humano m
dwarf enano m
gnome gnomo m
elf elfo m
orc orco m
troll trol m
undead no_muerto m
tauren tauren m
alliance alianza f
horde horda f
battleground campo_de_batalla m
pvp jcj m
corpse cadáver m
body cuerpo m
ghost fantasma m
spirit espíritu m
death muerte f
life vida f
fight pelea f
battle batalla f
attack ataque m
pull pull m
wipe wipe m
war guerra f
mount montura f
flight vuelo m
boat barco m
ship barco m
zeppelin zepelín m
tram tranvía m
portal portal m
summon invocación f
rez resurrección f
res resurrección f
invite invitación f
inv invitación f
trainer instructor m
vendor vendedor m
merchant mercader m
bank banco m
banker banquero m
inn posada f
tavern taberna f
flightpath ruta_de_vuelo f
hearth piedra_de_hogar f
graveyard cementerio m
repair reparación f
repairs reparaciones f reparaciones
mats materiales m materiales
material material m
materials materiales m materiales
tip propina f
discount descuento m
offer oferta f
deal trato m
stack montón m
bid puja f
auction subasta f
language idioma m
english inglés m
spanish español m
translator traductor m
computer ordenador m
internet internet m
lag lag m
bug bug m
addon addon m
keyboard teclado m
mouse ratón m
screen pantalla f
sound sonido m
music música f
picture imagen f
video vídeo m
family familia f
brother hermano m
sister hermana f
wife esposa f
husband marido m
mom mamá f
dad papá m
baby bebé m
girl chica f
boy chico m
dude tío m
mate colega m
bro hermano m
sir señor m
lady señora f
king rey m
queen reina f
god dios m
heart corazón m
head cabeza f
hand mano f
hands manos f manos
eye ojo m
eyes ojos m ojos
face cara f
foot pie m
feet pies m pies
blood sangre f
fire fuego m
frost escarcha f
ice hielo m
shadow sombra f
holy sagrado m
nature naturaleza f
arcane arcano m
poison veneno m
light luz f
dark oscuridad f
sun sol m
moon luna f
star estrella f
rain lluvia f
snow nieve f
wind viento m
earth tierra f
tree árbol m
grass hierba f
flower flor f
wood madera f
iron hierro m
steel acero m
silk seda f
wool lana f
linen lino m
mageweave tejido_mágico m
runecloth paño_rúnico m
bandage venda f
bandages vendas f vendas
arrow flecha f
arrows flechas f flechas
bullet bala f
bullets balas f balas
ammo munición f
quiver carcaj m
totem tótem m
form forma f
stealth sigilo m
trap trampa f
sheep oveja f
number número m
side lado m
reason razón f
chance oportunidad f
fault culpa f
story historia f
party fiesta f
lot montón m
bit poco m
kind tipo m
way manera f
sorry perdón m
]]

-- Adjectives: english spanish [pre] (pre = goes before the noun). Spanish is the masculine form.
P.adjs = [[
fucking puto pre
freaking pinche pre
good bueno pre
bad malo pre
great genial
big grande
large grande
huge enorme
small pequeño
little pequeño
tiny diminuto
long largo
short corto
tall alto
high alto
low bajo
new nuevo
old viejo
young joven
first primero pre
second segundo pre
third tercero pre
last último pre
next próximo pre
other otro pre
another otro pre
same mismo pre
only único pre
few pocos pre
many muchos pre
much mucho pre
more más pre
most más pre
less menos pre
enough suficiente pre
all todo pre
every cada pre
each cada pre
some algún pre
any ningún pre
no ningún pre
several varios pre
both ambos pre
whole entero
full lleno
empty vacío
easy fácil
hard difícil
difficult difícil
simple sencillo
fast rápido
quick rápido
slow lento
strong fuerte
weak débil
tough duro
rich rico
poor pobre
cheap barato
heavy pesado
light ligero
thick grueso
rugged robusto
sharp afilado
expensive caro
free gratis
nice bonito
pretty bonito
beautiful precioso
ugly feo
happy feliz
sad triste
angry enfadado
funny gracioso
crazy loco
stupid estúpido
smart listo
cool genial
awesome genial
amazing increíble
best mejor pre
better mejor pre
worst peor pre
worse peor pre
right correcto
wrong equivocado
correct correcto
true verdadero
real real
important importante
possible posible
impossible imposible
ready listo
busy ocupado
tired cansado
sleepy dormido
hungry hambriento
thirsty sediento
sick enfermo
dead muerto
alive vivo
lost perdido
safe seguro
sure seguro
dangerous peligroso
close cerca
near cerca
far lejos
open abierto
closed cerrado
done hecho
finished terminado
broken roto
hot caliente
cold frío
warm cálido
dark oscuro
bright brillante
black negro
white blanco
red rojo
blue azul
green verde
yellow amarillo
purple morado
orange naranja
grey gris
gray gris
brown marrón
pink rosa
epic épico
rare raro
uncommon poco_común
common común
legendary legendario
magic mágico
magical mágico
elite élite
hostile hostil
friendly amistoso
neutral neutral
human humano
undead no_muerto
evil malvado
holy sagrado
quiet tranquilo
loud ruidoso
fun divertido
boring aburrido
interesting interesante
weird raro
strange extraño
normal normal
special especial
different diferente
similar parecido
favorite favorito
own propio pre
spanish español
english inglés
mexican mexicano
american americano
online conectado
offline desconectado
away ausente
afk ausente
fine bien
ok bien
okay bien
welcome bienvenido
glad contento
fair justo
late tarde
early temprano
upset molesto
worried preocupado
scared asustado
confused confundido
bored aburrido
drunk borracho
naked desnudo
]]

-- Verbs: english spanish [past] [participle] (English irregular forms; regular ones are worked out).
P.verbs = [[
kiss besar
be ser was been
have tener had had
do hacer did done
go ir went gone
get conseguir got gotten
make hacer made made
say decir said said
tell decir told told
come venir came come
see ver saw seen
look mirar
watch mirar
know saber knew known
think creer thought thought
believe creer
take tomar took taken
give dar gave given
find encontrar found found
want querer
need necesitar
like gustar
love encantar
hate odiar
use usar
try intentar
help ayudar
kill matar
die morir
fight luchar fought fought
attack atacar
hit golpear hit hit
heal curar
tank tanquear
pull tirar
wait esperar
follow seguir
lead liderar led led
run correr ran run
walk caminar
fly volar flew flown
ride montar rode ridden
jump saltar
swim nadar swam swum
fall caer fell fallen
stay quedar
leave salir left left
quit salir quit quit
start empezar
begin empezar began begun
stop parar
finish terminar
end terminar
continue continuar
keep seguir kept kept
play jugar
win ganar won won
lose perder lost lost
buy comprar bought bought
sell vender sold sold
pay pagar paid paid
trade comerciar
cost costar cost cost
spend gastar spent spent
send enviar sent sent
mail enviar
give dar gave given
bring traer brought brought
carry llevar
put poner put put
open abrir
close cerrar
craft fabricar
build construir built built
cook cocinar
eat comer ate eaten
drink beber drank drunk
sleep dormir slept slept
rest descansar
sit sentar sat sat
stand estar_de_pie stood stood
learn aprender learnt learnt
teach enseñar taught taught
train entrenar
read leer read read
write escribir wrote written
speak hablar spoke spoken
talk hablar
ask preguntar
answer responder
call llamar
hear oír heard heard
listen escuchar
understand entender understood understood
remember recordar
forget olvidar forgot forgotten
mean significar meant meant
show mostrar showed shown
explain explicar
change cambiar
move mover
turn girar
check comprobar
search buscar
look_for buscar
turn_in entregar
hand_in entregar
wait_for esperar
look_at mirar
pick_up recoger
log_out desconectar
log_off desconectar
log_in conectar
hang_out pasar_el_rato
show_up aparecer
find_out descubrir
check_out mirar
whisper susurrar
message mandar_un_mensaje
look_around mirar_alrededor
hunt cazar
farm farmear
grind farmear
level subir_de_nivel
loot despojar
roll tirar
pass pasar
invite invitar
join unir
group agrupar
kick expulsar
accept aceptar
decline rechazar
share compartir
summon invocar
rez resucitar
res resucitar
revive revivir
resurrect resucitar
port teletransportar
teleport teletransportar
cast lanzar cast cast
buff bufear
sap aturdir
sheep polimorfar
stun aturdir
interrupt interrumpir
taunt provocar
mark marcar
target seleccionar
focus enfocar
protect proteger
save salvar
miss fallar
fail fallar
break romper broke broken
fix arreglar
repair reparar
equip equipar
wear llevar wore worn
enchant encantar
mine minar
skin desollar
fish pescar
gather recoger
collect recoger
pick recoger
drop soltar
grab coger
catch atrapar caught caught
throw lanzar threw thrown
shoot disparar shot shot
steal robar stole stolen
hide esconder hid hidden
clear limpiar
wipe morir
reset reiniciar
return volver
come_back volver
go_back volver
arrive llegar
reach llegar
enter entrar
exit salir
travel viajar
explore explorar
visit visitar
live vivir
work trabajar
happen pasar
seem parecer
feel sentir felt felt
hope esperar
wish desear
care importar
worry preocupar
agree acordar
let dejar let let
allow permitir
lend prestar lent lent
borrow pedir_prestado
owe deber
count contar
add añadir
remove quitar
choose elegir chose chosen
pick elegir
prefer preferir
guess adivinar
laugh reír
cry llorar
smile sonreír
dance bailar
sing cantar
wake despertar woke woken
add añadir
afford permitirse
deserve merecer
offer ofrecer
promise prometer
thank agradecer
bother molestar
annoy molestar
report reportar
ignore ignorar
block bloquear
spam spamear
type escribir
translate traducir
log conectar
lag ir_con_lag
]]

-- Single words that just swap (pronouns, prepositions, adverbs...). english spanish
P.words = [[
this esto
ever alguna_vez
and y
or o
but pero
because porque
cuz porque
cause porque
bc porque
so así_que
if si
then entonces
than que
when cuando
where dónde
why por_qué
how cómo
who quién
which cuál
whose de_quién
what qué
with con
without sin
for para
from de
of de
in en
on en
at en
into dentro_de
onto sobre
to a
about sobre
around alrededor_de
near cerca_de
by por
through por
over sobre
under debajo_de
above encima_de
below debajo_de
behind detrás_de
before antes_de
after después_de
between entre
against contra
during durante
until hasta
till hasta
since desde
like como
as como
also también
too también
very muy
really muy
so tan
pretty bastante
quite bastante
just solo
only solo
still todavía
already ya
yet todavía
again otra_vez
always siempre
never nunca
sometimes a_veces
often a_menudo
usually normalmente
now ahora
soon pronto
later luego
today hoy
tonight esta_noche
tomorrow mañana
yesterday ayer
here aquí
there allí
everywhere en_todas_partes
somewhere en_algún_sitio
nowhere en_ninguna_parte
up arriba
down abajo
back atrás
away fuera
together juntos
alone solo
almost casi
maybe quizás
probably probablemente
actually en_realidad
exactly exactamente
only solo
even incluso
well bien
fast rápido
quickly rápido
slowly despacio
first primero
last último
more más
less menos
most más
much mucho
lot mucho
little poco
all todo
everything todo
nothing nada
something algo
anything algo
everyone todos
everybody todos
somebody alguien
someone alguien
anybody alguien
anyone alguien
nobody nadie
none ninguno
both ambos
either cualquiera
neither ninguno
please por_favor
yes sí
no no
not no
ok vale
okay vale
hello hola
hi hola
thanks gracias
sorry perdón
once una_vez
twice dos_veces
one uno
two dos
three tres
four cuatro
five cinco
six seis
seven siete
eight ocho
nine nueve
ten diez
twenty veinte
hundred cien
thousand mil
lvl nivel
lv nivel
asap lo_antes_posible
btw por_cierto
imo en_mi_opinión
ofc claro
tho aunque
though aunque
although aunque
while mientras
else más
instead en_vez
anyway de_todos_modos
]]

-- English irregular plurals that aren't just "+s"

-- Spanish verbs that don't follow the rules. pres/pret = yo, tú, él, nosotros, ellos
P.irregular = {
    ser = { pres = "soy,eres,es,somos,son", pret = "fui,fuiste,fue,fuimos,fueron", imperf = "era,eras,era,éramos,eran", imp = "sé", subj = "seas", pp = "sido", ger = "siendo" },
    estar = { pres = "estoy,estás,está,estamos,están", pret = "estuve,estuviste,estuvo,estuvimos,estuvieron", imperf = "estaba,estabas,estaba,estábamos,estaban", imp = "está", subj = "estés" },
    ir = { pres = "voy,vas,va,vamos,van", pret = "fui,fuiste,fue,fuimos,fueron", imp = "ve", subj = "vayas", ger = "yendo" },
    haber = { pres = "he,has,ha,hemos,han", pret = "hube,hubiste,hubo,hubimos,hubieron", cond = "habr" },
    dar = { pres = "doy,das,da,damos,dan", pret = "di,diste,dio,dimos,dieron", subj = "des" },
    decir = { pres = "digo,dices,dice,decimos,dicen", pret = "dije,dijiste,dijo,dijimos,dijeron", imp = "di", pp = "dicho", ger = "diciendo", cond = "dir" },
    ["oír"] = { pres = "oigo,oyes,oye,oímos,oyen", pret = "oí,oíste,oyó,oímos,oyeron", ger = "oyendo", pp = "oído" },
    tener = { yo = "tengo", stem = "ie", pret = "tuve,tuviste,tuvo,tuvimos,tuvieron", imp = "ten", cond = "tendr" },
    venir = { yo = "vengo", stem = "ie", pret = "vine,viniste,vino,vinimos,vinieron", imp = "ven", ger = "viniendo", cond = "vendr" },
    hacer = { yo = "hago", pret = "hice,hiciste,hizo,hicimos,hicieron", imp = "haz", pp = "hecho", cond = "har" },
    poner = { yo = "pongo", pret = "puse,pusiste,puso,pusimos,pusieron", imp = "pon", pp = "puesto", cond = "pondr" },
    salir = { yo = "salgo", imp = "sal", cond = "saldr" },
    traer = { yo = "traigo", pret = "traje,trajiste,trajo,trajimos,trajeron", ger = "trayendo", pp = "traído" },
    saber = { yo = "sé", pret = "supe,supiste,supo,supimos,supieron", subj = "sepas", cond = "sabr" },
    poder = { stem = "ue", pret = "pude,pudiste,pudo,pudimos,pudieron", ger = "pudiendo", cond = "podr" },
    querer = { stem = "ie", pret = "quise,quisiste,quiso,quisimos,quisieron", cond = "querr" },
    ver = { yo = "veo", pret = "vi,viste,vio,vimos,vieron", pp = "visto" },
    conocer = { yo = "conozco" },
    parecer = { yo = "parezco" },
    ofrecer = { yo = "ofrezco" },
    merecer = { yo = "merezco" },
    agradecer = { yo = "agradezco" },
    caer = { yo = "caigo", ger = "cayendo", pp = "caído" },
    leer = { ger = "leyendo", pp = "leído" },
    construir = { pres = "construyo,construyes,construye,construimos,construyen", ger = "construyendo" },
    seguir = { yo = "sigo", stem = "i", ger = "siguiendo" },
    conseguir = { yo = "consigo", stem = "i", ger = "consiguiendo" },
    elegir = { yo = "elijo", stem = "i", ger = "eligiendo" },
    recoger = { yo = "recojo" },
    coger = { yo = "cojo" },
    pedir = { stem = "i" }, repetir = { stem = "i" }, servir = { stem = "i" }, ["reír"] = { pres = "río,ríes,ríe,reímos,ríen" },
    ["sonreír"] = { pres = "sonrío,sonríes,sonríe,sonreímos,sonríen" },
    pensar = { stem = "ie" }, empezar = { stem = "ie" }, entender = { stem = "ie" }, perder = { stem = "ie" },
    cerrar = { stem = "ie" }, sentir = { stem = "ie" }, preferir = { stem = "ie" }, despertar = { stem = "ie" },
    sentar = { stem = "ie" }, ["enseñar"] = {}, gustar = {}, encantar = {},
    encontrar = { stem = "ue" }, volver = { stem = "ue", pp = "vuelto" }, devolver = { stem = "ue", pp = "devuelto" },
    dormir = { stem = "ue" }, morir = { stem = "ue", pp = "muerto" }, costar = { stem = "ue" }, contar = { stem = "ue" },
    recordar = { stem = "ue" }, mostrar = { stem = "ue" }, mover = { stem = "ue" }, volar = { stem = "ue" },
    probar = { stem = "ue" }, jugar = { stem = "ue" }, soltar = { stem = "ue" }, acordar = { stem = "ue" },
    escribir = { pp = "escrito" }, abrir = { pp = "abierto" }, romper = { pp = "roto" }, despertar2 = {},
    continuar = { pres = "continúo,continúas,continúa,continuamos,continúan" },
    enviar = { pres = "envío,envías,envía,enviamos,envían" },
}

-- Spanish chat -> English, for the gloss under other players' messages (checked before anything else)
P.rev = [[
puta madre = holy shit
puta = whore / fucking
puto = fucking
joder = fuck
jodido = fucked
carajo = fuck
mierda = shit
coño = damn / cunt
cabrón = bastard
cabron = bastard
pendejo = asshole
pendeja = asshole
verga = dick
pinche = fucking
chinga tu madre = fuck your mother
chingada = fucking hell
vete a la mierda = fuck off
hijo de puta = son of a bitch
hdp = son of a bitch
no mames = no way
culero = asshole
marica = pussy
maricón = faggot
gilipollas = asshole
cállate = shut up
callate = shut up
estas loco = you're crazy
estás loco = you're crazy
estas loca = you're crazy
estás loca = you're crazy
estas = you're
estás = you're
está = is
estoy = I'm
estamos = we're
estan = they're
están = they're
hola = hi
buenas = hi
buenos días = good morning
buenas tardes = good afternoon
buenas noches = good night
qué tal = how's it going
que tal = how's it going
cómo estás = how are you
como estas = how are you
cómo andas = how are you
gracias = thanks
muchas gracias = thanks a lot
de nada = you're welcome
por favor = please
porfa = please
plis = please
perdón = sorry
lo siento = sorry
vale = ok
dale = ok, go ahead
venga = come on
claro = sure
sí = yes
si = if
no = no
ya = already / ok
ya voy = coming
voy = I'm going
voy a = I'm going to
vas a = you're going to
va a = is going to
vamos a = we're going to
van a = they're going to
tengo que = I have to
tienes que = you have to
tiene que = has to
tenemos que = we have to
tienen que = they have to
hay que = we need to
puedo = I can
puedes = you can
puede = can
podemos = we can
pueden = they can
podría = could
podrías = could you
debo = I must
debes = you should
debería = should
quiero = I want
quieres = do you want
quiere = wants
gracias por = thanks for
irme = leave
irte = leave
irse = leave
irnos = leave
sois = you guys are
estáis = you guys are
tenéis = you guys have
queréis = you guys want
podéis = you guys can
vosotros = you guys
me llamo = my name is
cómo te llamas = what's your name
qué nivel eres = what level are you
que nivel eres = what level are you
vamos = let's go
espera = wait
espérame = wait for me
un momento = one moment
un segundo = one sec
ahora vuelvo = brb
me voy = I'm leaving
me tengo que ir = I have to go
adiós = bye
chao = bye
nos vemos = see you
hasta luego = see you later
hasta mañana = see you tomorrow
buena suerte = good luck
bien hecho = well done
buen trabajo = good job
felicidades = congrats
enhorabuena = congrats
jaja = haha
jajaja = hahaha
jeje = hehe
xd = xD
me gusta = I like
me gustan = I like
te gusta = you like
le gusta = likes
nos gusta = we like
les gusta = they like
me encanta = I love
me gustaría = I would like
no sé = I don't know
no se = I don't know
lo sé = I know
ni idea = no idea
qué pasa = what's up
que pasa = what's up
qué haces = what are you doing
que haces = what are you doing
dónde estás = where are you
donde estas = where are you
de dónde eres = where are you from
cuánto cuesta = how much is it
cuanto cuesta = how much is it
cuánto = how much
cuanto = how much
cuántos = how many
por qué = why
porque = because
pq = because/why
xq = because/why
tmb = also
tb = also
también = also
q = what/that
k = what/that
ke = what/that
qe = what/that
dnd = where
bn = good
toy = I'm
ta = it's
está bien = it's ok
esta bien = it's ok
de acuerdo = agreed
estoy de acuerdo = I agree
busco grupo = looking for group
busca grupo = looking for group
buscamos = we're looking for
falta = we need
faltan = we need
falta tanque = need a tank
falta healer = need a healer
falta sanador = need a healer
alguien = anyone
alguien tiene = does anyone have
alguien vende = anyone selling
alguien sabe = does anyone know
alguien para = anyone up for
quién = who
quien = who
invita = invite
invítame = invite me
invitame = invite me
inv = inv
sígueme = follow me
sigueme = follow me
ven = come
ven aquí = come here
aquí = here
aqui = here
allí = there
alli = there
ahí = there
ahi = there
cúrame = heal me
curame = heal me
sin maná = out of mana
sin mana = out of mana
cuidado = careful
para = for
tira = pull
tío = dude
tio = dude
wey = dude
güey = dude
bro = bro
chido = cool
mola = cool
guay = cool
genial = great
la verdad = honestly
en serio = seriously
oye = hey
mira = look
pues = well
entonces = so
nada = nothing
ninguno = none
todos = everyone
todo = everything
hablas inglés = do you speak English
hablas ingles = do you speak English
no hablo inglés = I don't speak English
no hablo ingles = I don't speak English
sabes inglés = do you know English
no entiendo = I don't understand
entiendo = I understand
mazmorra = dungeon
banda = raid
hermandad = guild
misión = quest
mision = quest
misiones = quests
subir de nivel = level up
subí de nivel = I dinged
nivel = level
de = of
del = of the
al = to the
el = the
la = the
los = the
las = the
un = a
una = a
y = and
o = or
pero = but
en = in
con = with
conmigo = with me
contigo = with you
sin = without
muy = very
más = more
mas = more
menos = less
se = 
le = him
les = them
te = you
yo = I
tú = you
tu = your
él = he
ella = she
nosotros = we
ellos = they
ustedes = you guys
mi = my
mis = my
tus = your
su = his/her
sus = their
esto = this
eso = that
este = this
esta = this
ese = that
esa = that
que = that
a = to
]]
