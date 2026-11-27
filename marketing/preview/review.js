const words = {
  en: {
    heading: "Campaign media gallery", language: "Language", screens: "Store screenshots", film: "Gameplay trailer", download: "Download the trailer",
    names: ["Neon Frontier", "Battle draft", "Station arsenal", "Boss encounter", "Campaign map", "Permanent upgrades"]
  },
  tr: {
    heading: "Kampanya medya galerisi", language: "Dil", screens: "Mağaza görselleri", film: "Oynanış fragmanı", download: "Fragmanı indir",
    names: ["Neon Sınırı", "Savaş içi seçim", "İstasyon cephaneliği", "Boss karşılaşması", "Kariyer haritası", "Kalıcı geliştirmeler"]
  }
};
const el = id => document.getElementById(id);
function render() {
  const locale = el("locale").value;
  const t = words[locale];
  const base = "../website/media/" + locale + "/";
  document.documentElement.lang = locale;
  document.title = "VOLLEYWAKE · " + t.heading;
  el("heading").textContent = t.heading;
  el("language").textContent = t.language;
  el("screens-title").textContent = t.screens;
  el("video-title").textContent = t.film;
  el("trailer").textContent = t.download;
  el("trailer").href = base + "trailer.mp4";
  el("film").src = el("trailer").href;
  el("film").poster = base + "poster.webp";
  el("film").setAttribute("aria-label", t.film);
  el("posters").replaceChildren(...t.names.map((title, i) => {
    const link = document.createElement("a");
    const image = document.createElement("img");
    const caption = document.createElement("span");
    const number = String(i + 1).padStart(2,"0");
    link.href = "../store/google/phone/" + locale + "/" + number + ".png";
    image.src = base + number + ".webp";
    image.alt = "";
    image.width = 648;
    image.height = 1152;
    caption.textContent = title;
    link.append(image, caption);
    return link;
  }));
}
el("locale").addEventListener("change", render);
render();
