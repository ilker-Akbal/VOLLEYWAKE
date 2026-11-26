const labels = {
 tr:{heading:"Marka ve medya karşılaştırması",language:"Önizleme dili","name-title":"Mağaza adı ve küçük ikon","choose-name":"İsim adayı","choose-size":"İkon boyutu","screens-title":"Altı mağaza görseli","video-title":"Kısa videolar",trailer:"Ana fragman",study:"İlk görüşmede",results:"Henüz katılımcı veya dönüşüm sonucu yok. Her soruda yanıt veren kişi sayısını, davet edilenleri ve gerçekten deneyenleri ayrı kaydedin.",copy:"Düşman ateşini yakala, güçleri birleştir ve geri gönder.",icons:["Yakalama kalkanı","Ters salvo","İz çekirdeği"],groups:["Mekanik merakı","Beceri","Beceri","Zincirleme imha","Güç birleşimi","Boss karşılığı"],questions:["İlk kareye baktığında oyuncu ne yapıyor?","Kendi sözlerinle bir karşı atışı anlat.","Hangi görseli veya videoyu tekrar açmak istersin?","Oyunu denemeyi seçiyor musun? İlk tur bittiğinde tekrar oynamayı seçiyor musun?","Oynadıktan sonra tanıtımla deneyim ne kadar örtüştü?"]},
 en:{heading:"Brand and media comparison",language:"Preview language","name-title":"Store name and small icon","choose-name":"Candidate name","choose-size":"Icon size","screens-title":"Six store screenshots","video-title":"Short films",trailer:"Main gameplay trailer",study:"First-viewer session",results:"No participant or conversion results are available. Record respondents, invited participants and actual players separately for each metric.",copy:"Catch enemy fire, combine powers and send every attack back.",icons:["Catch shield","Turn salvo","Wake core"],groups:["Mechanic curiosity","Timing skill","Timing skill","Chain satisfaction","Power combinations","Boss counterplay"],questions:["What does the player do in the first frame?","Describe a counterattack in your own words.","Which image or video would you open again?","Would you choose to try a run? After playing, would you voluntarily start another?","How closely did the footage match the game you played?"]}};
const ids=["their-ammo","perfect-catch","perfect-return","chain-reaction","power-combo","boss-counter"];
const titles={en:["Their Ammo. Your Weapon.","Perfect Catch","Perfect Return","Chain Reaction","Fusion, Split and Echo","Boss Counterattack"],tr:["Onların mühimmatı. Senin silahın.","Kusursuz yakalama","Kusursuz karşılık","Zincirleme imha","Füzyon, Bölünme ve Yankı","Boss karşı saldırısı"]};
const el=id=>document.getElementById(id);
function icons(){
 const locale=el("locale").value, size=el("size").value, text=el("name").value;
 el("icons").style.setProperty("--sample",size+"px");
 el("icons").replaceChildren(...["catch-shield","turn-salvo","wake-core"].map((id,i)=>{
  const fig=document.createElement("figure"),pic=document.createElement("img"),cap=document.createElement("figcaption"),title=document.createElement("b");
  pic.src="../icons/"+id+"/preview-"+size+".png";pic.width=Number(size);pic.height=Number(size);pic.alt=labels[locale].icons[i];title.textContent=text;
  cap.append(title,document.createTextNode(labels[locale].icons[i]));fig.append(pic,cap);return fig;
 }));
}
function render(){
 const lang=el("locale").value, d=labels[lang];document.documentElement.lang=lang;
 for(const id of ["heading","language","name-title","choose-name","choose-size","screens-title","video-title","trailer","study","results","copy"])el(id).textContent=d[id];
 el("trailer").href="../trailers/"+lang+"/gameplay-trailer.mp4";icons();
 el("posters").replaceChildren(...ids.map((_,i)=>{
  const a=document.createElement("a"),img=document.createElement("img");let n=String(i+1).padStart(2,"0");a.href="../website/media/"+lang+"/"+n+".webp";img.src=a.href;img.alt=d["screens-title"]+" · "+(i+1);a.append(img);return a;
 }));
 el("clips").replaceChildren(...ids.map((id,i)=>{
  const article=document.createElement("article"),h=document.createElement("h3"),p=document.createElement("p"),v=document.createElement("video");
  h.textContent=titles[lang][i];p.textContent=d.groups[i];v.controls=true;v.playsInline=true;v.preload="none";v.poster="posters/"+lang+"/"+id+".jpg";v.src="../social/"+lang+"/"+id+".mp4";v.setAttribute("aria-label",h.textContent);article.append(v,p,h);return article;
 }));
 el("prompts").replaceChildren(...d.questions.map(q=>{const li=document.createElement("li");li.textContent=q;return li;}));
}
el("locale").addEventListener("change",render);el("size").addEventListener("change",icons);el("name").addEventListener("change",icons);render();
