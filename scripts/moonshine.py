# Offline English recognition using ZEHEN's recommended Moonshine v2 model.
# ZEHEN attribution and AGPL license: third_party/ZEHEN/NOTICE.md and LICENSE.
import os, sys, pathlib, wave, array, math, json
base=pathlib.Path(__file__).resolve().parent.parent / ".leo-voice"
sys.path.insert(0,str(base/"packages"))
def main():
    import sherpa_onnx
    model=base/"model"
    rec=sherpa_onnx.OfflineRecognizer.from_moonshine_v2(encoder=str(model/"encoder_model.ort"),decoder=str(model/"decoder_model_merged.ort"),tokens=str(model/"tokens.txt"),num_threads=2)
    if sys.argv[1:]==["--self-test"]: return {"ready":True,"model":"Moonshine v2 English","offline":True}
    wav=pathlib.Path(os.environ["LEO_VOICE_WAV"])
    with wave.open(str(wav),"rb") as f:
        if f.getframerate()!=16000 or f.getsampwidth()!=2 or f.getnchannels()!=1 or f.getnframes()>160000: raise ValueError("Expected short mono 16 kHz mic recording")
        pcm=array.array("h",f.readframes(f.getnframes()))
    if not pcm or math.sqrt(sum(x*x for x in pcm)/len(pcm))<65: raise ValueError("No clear speech detected. Speak closer to the microphone.")
    st=rec.create_stream()
    st.accept_waveform(16000,[x/32768.0 for x in pcm])
    rec.decode_stream(st)
    result=st.result.text.strip().strip('"')
    if not result or len(result)>2000: raise ValueError("No usable speech recognized. Try again.")
    return {"text":result,"grammar":"Moonshine offline","confidence":None}
try: print(json.dumps(main(),ensure_ascii=True))
except Exception as e: print(json.dumps({"error":str(e)},ensure_ascii=True))

