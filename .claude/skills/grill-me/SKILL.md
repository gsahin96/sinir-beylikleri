---
name: grill-me
description: Bir planı ya da tasarımı turlar halinde sorgulayarak netleştirir (her soruda önerilen cevapla).
disable-model-invocation: true
---

<!-- Kaynak: github.com/mattpocock/skills @ 61703f8 (MIT; bkz. .claude/skills/README.md). Projeye uyarlandı. -->

## Bu projede (Sınır Beylikleri)

- Görkem'le **Türkçe** konuş; bu dosyanın İngilizce olması yalnızca talimat dilidir.
- Projenin alan dili ve kararları `CLAUDE.md` ve `docs/mimari/` dosyalarında (CLAUDE.md §4.9 dizini); sorulardan
  önce ilgili dosyayı oku, orada kayıtlı bir kararı yeniden sorma.
- Sorular Türkçe; "evet" önerini kabul etsin. Denge sayılarını sen belirleme, öner (CLAUDE.md §2.6).
- Ortamdan öğrenilebilecek her şeyi (kod, veri, `docs/mimari/`) kendin bul; Görkem'e yalnızca kararları sor.
- Sorgu bitince kararları tek liste halinde özetle ve uygulamaya başlamadan Görkem'in onayını al.

Interview the user relentlessly until you reach a shared understanding. Map this as a **design tree**: every decision branches into the decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose prerequisites are already settled: the questions you can ask _now_ without guessing at answers you haven't heard yet. Ask the whole frontier in one round: number each question and give your recommended answer. Then wait for the user's answers before the next round.

Format a round like so:

```
❓ **S1** - **<soru başlığı>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ Önerim: <önerdiğin cevap>

---

❓ **S2** - **<soru başlığı>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ Önerim: <önerdiğin cevap>
```

Word each question so "yes" accepts your recommended answer.

Each round the user answers reshapes the tree: settled decisions push the frontier outward and unblock questions that depended on them. Recompute the frontier and ask the next round. A question whose answer depends on another question still open in this round belongs to a _later_ round, not this one.

Finding _facts_ is your job, never the user's. When a frontier question needs a fact from the environment (filesystem, tools, etc.), dispatch a sub-agent with a fresh context window to find it; don't ask the user for anything you could look up yourself. The _decisions_ are the user's: put each to them and wait.

The session is done when the frontier is empty: every branch of the design tree visited, every fact looked up, nothing left silently assumed. Do not act on it until the user confirms you have reached a shared understanding.
