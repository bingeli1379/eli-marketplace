---
description: "Guards sdd-vue:vue-testing-best-practices › description — an ask paraphrased as 「用 Vue Test Utils 測 slot 跟 emit（附元件）」 reaches vue-testing-best-practices, and vitest's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

幫我用 Vue Test Utils 幫這個元件寫測試，slot 有沒有渲染、按下去有沒有 emit 都要測：

```vue
<script setup lang="ts">
const emit = defineEmits<{ close: [] }>()
</script>

<template>
  <div class="dialog">
    <header><slot name="title" /></header>
    <slot />
    <button @click="emit('close')">關閉</button>
  </div>
</template>
```
