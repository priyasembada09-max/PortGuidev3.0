import { createClient } from "npm:@supabase/supabase-js@2";
const headers={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS","Content-Type":"application/json"};
const reply=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers});
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response(null,{headers});
 if(req.method!=="POST")return reply({error:"Method not allowed"},405);
 const token=req.headers.get("Authorization");
 if(!token)return reply({error:"Login required"},401);
 const client=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_ANON_KEY")!,{global:{headers:{Authorization:token}}});
 const {data:{user},error}=await client.auth.getUser();
 if(error||!user)return reply({error:"Login required"},401);
 // Disabled by default until a production rate limiter and spending limits are configured.
 if(Deno.env.get("PORTGUIDE_AI_ENABLED")!=="true")return reply({error:"AI backend not enabled"},503);
 try{
 const {question}=await req.json();
 if(typeof question!=="string"||question.length>500||!question.trim())return reply({error:"Invalid question"},400);
 const key=Deno.env.get("OPENAI_API_KEY");
 if(!key)return reply({error:"AI not configured"},503);
 const response=await fetch("https://api.openai.com/v1/chat/completions",{method:"POST",headers:{Authorization:"Bearer "+key,"Content-Type":"application/json"},body:JSON.stringify({model:Deno.env.get("OPENAI_MODEL")||"gpt-4.1-mini",max_tokens:300,messages:[{role:"system",content:"You are a PortGuide prototype information assistant. Answer in Indonesian. You have no verified live port data. Never invent routes, contacts or operational conditions. For emergencies direct users to official responders. Do not request personal data."},{role:"user",content:question}]})});
 if(!response.ok)return reply({error:"AI service unavailable"},502);
 const result=await response.json();return reply({answer:result.choices?.[0]?.message?.content||"Tidak ada jawaban."});
 }catch{return reply({error:"Request failed"},400)}
});