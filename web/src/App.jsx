// INTENTIONALLY VULNERABLE demo code.
import React from "react";

const API_KEY = "9f8b7c6d5e4a3b2c1d0e9f8a7b6c5d4e";  // hard-coded API key

export default function App({ comment }) {
  const unused = 42;
  const calc = (expr) => eval(expr);                  // code injection
  const obj = {};
  const key = location.hash.slice(1);
  obj[key] = 1;                                       // object injection sink
  return (
    <div>
      <h1>Demo</h1>
      <div dangerouslySetInnerHTML={{ __html: comment }} />  {/* XSS */}
      <button onClick={() => calc("1+1")}>calc</button>
    </div>
  );
}
