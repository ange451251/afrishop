import type { Config } from "tailwindcss";
const config: Config = { content: ["./app/**/*.{js,ts,jsx,tsx,mdx}", "./components/**/*.{js,ts,jsx,tsx,mdx}"], theme: { extend: { colors: { brand: { green: "#16A34A", orange: "#F5A623", navy: "#172033" } } } }, plugins: [] };
export default config;
