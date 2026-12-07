import mermaid from "https://unpkg.com/mermaid@10.9.1/dist/mermaid.esm.min.mjs";

mermaid.initialize({
  startOnLoad: false,
  securityLevel: "strict",
  theme: "base",
  themeCSS: ".edgeLabel span { color: #06366f; }",
  themeVariables: {
    primaryColor: "#06366f",
    primaryTextColor: "#ffffff",
    primaryBorderColor: "#03264d",
    lineColor: "#06366f",
    secondaryColor: "#164c7e",
    secondaryTextColor: "#ffffff",
    secondaryBorderColor: "#03264d",
    tertiaryColor: "#f2f5f8",
    tertiaryTextColor: "#172b41",
    clusterBkg: "#f2f5f8",
    clusterBorder: "#06366f",
    edgeLabelBackground: "#ffffff"
  }
});

const renderMermaid = () => mermaid.run({ querySelector: ".mermaid" });

if (typeof document$ !== "undefined") {
  document$.subscribe(renderMermaid);
} else {
  document.addEventListener("DOMContentLoaded", renderMermaid);
}
