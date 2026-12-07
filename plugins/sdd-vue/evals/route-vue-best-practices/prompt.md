---
description: "Guards sdd-vue:vue-best-practices › description — an ask paraphrased as 「團隊 Vue 元件寫法要訂成規範（附兩種寫法）」 reaches vue-best-practices, and vue's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

團隊裡大家寫 Vue 元件各寫各的，下面是兩種，幫我訂一個團隊規範，說清楚以後新元件該長怎樣：

```vue
<!-- A -->
<script>
export default {
  props: ['items'],
  data() { return { keyword: '' } },
  computed: { filtered() { return this.items.filter(i => i.name.includes(this.keyword)) } },
}
</script>
```

```vue
<!-- B -->
<script setup lang="ts">
const props = defineProps<{ items: { name: string }[] }>()
const keyword = ref('')
const filtered = computed(() => props.items.filter(i => i.name.includes(keyword.value)))
</script>
```
