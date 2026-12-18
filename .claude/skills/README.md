# Proje becerileri (`.claude/skills/`)

Görkem'in isteğiyle (2026-12-18) [mattpocock/skills](https://github.com/mattpocock/skills) deposundan seçilen dört
beceri, commit `61703f8f71d668e40369940cc95e0d758d02e67b`'den kopyalanıp projeye uyarlandı (Türkçe konuşma, `CLAUDE.md` + `docs/mimari/` karar düzeni,
Godot test komutları). Eklentinin tamamı kurulmadı: GitHub Issues / PR akışı ve ayrı `GLOSSARY.md` / ADR düzeni
projeye uymuyor. Bağlı beceriler (grilling, writing-for-agents, codebase-design) ayrı beceri değil, çağıran becerinin
klasöründe başvuru dosyası: her oturumda bağlama girmezler.

| Beceri | Nasıl çağrılır | Ne yapar |
|---|---|---|
| `grill-me` | `/grill-me` | Bir planı turlar halinde sorgular; her soruda önerilen cevap, "evet" kabul eder |
| `diagnosing-bugs` | Hata bildirilince kendiliğinden (ya da `/diagnosing-bugs`) | Önce hatayı tekrarlayan bir döngü, sonra daraltma, hipotezler, düzeltme ve regresyon testi |
| `retro` | `/retro` | Oturumdan sonra çalışma ortamını (CLAUDE.md, testler, araçlar) iyileştirme önerileri |
| `improve-codebase-architecture` | `/improve-codebase-architecture` | Kodda derinleştirilebilecek modülleri tarar, HTML raporu açar, seçileni sorgular |

Güncellemek: kaynak depodaki aynı dosyalarla karşılaştırıp uyarlamaları koruyarak elle (otomatik güncelleme yok).

## Lisans (kaynak deponun MIT lisansı)

```
MIT License

Copyright (c) 2026 Matt Pocock

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
