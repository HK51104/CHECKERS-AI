import React from "react";
import { createRoot } from "react-dom/client";
import App from "./App.jsx";
import "./styles.css";

// Shows any crash on the page instead of leaving it blank.
class ErrorBoundary extends React.Component {
  constructor(props) {
    super(props);
    this.state = { error: null };
  }

  static getDerivedStateFromError(error) {
    return { error };
  }

  render() {
    if (this.state.error) {
      const text = this.state.error.stack || String(this.state.error);
      return (
        <div
          style={{
            padding: 24,
            color: "#ffb4a0",
            fontFamily: "monospace",
            whiteSpace: "pre-wrap",
          }}
        >
          <h2>Something went wrong</h2>
          {text}
        </div>
      );
    }
    return this.props.children;
  }
}

createRoot(document.getElementById("root")).render(
  <React.StrictMode>
    <ErrorBoundary>
      <App />
    </ErrorBoundary>
  </React.StrictMode>
);