---
description: "Guards sdd-vue:vue-pinia-best-practices › description — an ask paraphrased as 「這個 store 太肥了要怎麼拆（附 store）」 reaches vue-pinia-best-practices, and pinia's description does not claim it"
tags: [routing]
max_turns: 6
allowed_tools: [Skill]
plugins: ["../..", "../../../sdd"]
---

這個 store 越長越肥，幫我規劃要怎麼拆、邊界怎麼切：

```ts
export const useAppStore = defineStore('app', () => {
  const user = ref<User | null>(null)
  const token = ref('')
  const cart = ref<CartItem[]>([])
  const products = ref<Product[]>([])
  const productFilter = ref('')
  const toastQueue = ref<string[]>([])
  const cartTotal = computed(() => cart.value.reduce((s, i) => s + i.price * i.qty, 0))
  const visibleProducts = computed(() => products.value.filter(p => p.name.includes(productFilter.value)))
  async function login(name: string, pw: string) { /* sets user, token, then reloads cart */ }
  async function addToCart(p: Product) { /* pushes to cart, shows a toast */ }
  async function loadProducts() { /* fetch with token */ }
  return { user, token, cart, products, productFilter, toastQueue, cartTotal, visibleProducts, login, addToCart, loadProducts }
})
```
