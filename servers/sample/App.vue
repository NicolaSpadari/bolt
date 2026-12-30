<script setup lang="ts">
import { computed, ref } from 'vue'

const user = ref({ nickname: 'Ada', age: 36 })
const adult = computed(() => user.value.age >= 18)
const wrong: number = 'text'
</script>

<template>
	<section :class="{ adult }" @click="user.age++">
		<p>{{ user }}</p>
	</section>
</template>

<style lang="scss" scoped>
.adult { color: red; }
</style>
