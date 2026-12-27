import type { Metadata } from "next";
import "./globals.css";
export const metadata: Metadata = { title: "AFRISHOP — Le commerce africain, simplement", description: "Découvrez des produits et des boutiques indépendantes sur AFRISHOP." };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="fr"><body>{children}</body></html>; }
