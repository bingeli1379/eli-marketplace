---
description: "Guards sdd-vue:tailwind-best-practices › description — an ask paraphrased as 「整理現有 Tailwind class（附 template）」 reaches tailwind-best-practices, and tailwindcss's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

這是專案裡現有的 template，幫我整理這些 Tailwind class，看哪裡該收斂：

```html
<button class="px-[13px] py-[7px] bg-[#3b82f6] text-white rounded-[6px] hover:bg-[#2563eb] bg-opacity-90">送出</button>
<button class="px-[13px] py-[7px] bg-[#3b82f6] text-white rounded-[6px] hover:bg-[#2563eb] bg-opacity-90">儲存</button>
<div class="w-[317px] mt-[22px] shadow-sm ring-1 ring-black ring-opacity-5">...</div>
```
