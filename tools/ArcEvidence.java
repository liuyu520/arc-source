// Import analysis/Arc.arm64 with its normal Mach-O loader, then run this Ghidra script.
// @category ArcReplica
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.app.cmd.disassemble.DisassembleCommand;
import ghidra.program.model.address.Address;
import ghidra.program.model.address.AddressSet;
import ghidra.program.model.listing.Function;
import ghidra.program.model.symbol.SourceType;
import java.io.File;
import java.nio.file.Files;
import java.nio.charset.StandardCharsets;
import com.google.gson.*;

public class ArcEvidence extends GhidraScript {
    public void run() throws Exception {
        String[] args = getScriptArgs();
        if (args.length != 2) throw new IllegalArgumentException("ArcEvidence.java function-targets.json output-directory");
        JsonArray targets = JsonParser.parseString(Files.readString(new File(args[0]).toPath())).getAsJsonArray();
        File output = new File(args[1]); output.mkdirs();
        File contextFile = new File(new File(args[0]).getParentFile(), "function-context.json");
        if (contextFile.exists()) {
            JsonArray context = JsonParser.parseString(Files.readString(contextFile.toPath())).getAsJsonArray();
            for (JsonElement item : context) {
                JsonObject entry = item.getAsJsonObject();
                Address address = toAddr(Long.parseUnsignedLong(entry.get("address").getAsString().substring(2), 16));
                Address end = toAddr(Long.parseUnsignedLong(entry.get("end").getAsString().substring(2), 16));
                if (getFunctionAt(address) == null) currentProgram.getFunctionManager().createFunction("arc_context_" + address, address, new AddressSet(address,end.subtract(1)),SourceType.USER_DEFINED);
            }
        }
        DecompInterface decompiler = new DecompInterface();
        decompiler.openProgram(currentProgram);
        int succeeded = 0;
        int failed = 0;
        try {
            for (JsonElement item : targets) {
                if (monitor.isCancelled()) break;
                String hex = item.getAsJsonObject().get("address").getAsString();
                Address address = toAddr(Long.parseUnsignedLong(hex.substring(2), 16));
                String endHex = item.getAsJsonObject().get("end").getAsString();
                Address end = toAddr(Long.parseUnsignedLong(endHex.substring(2), 16));
                AddressSet bodySet = new AddressSet(address, end.subtract(1));
                new DisassembleCommand(address, bodySet, true).applyTo(currentProgram, monitor);
                Function function = getFunctionAt(address);
                if (function == null) function = currentProgram.getFunctionManager().createFunction("arc_evidence_" + hex.substring(2), address, bodySet, SourceType.USER_DEFINED);
                else function.setBody(bodySet);
                if (function == null) { printerr("No function: " + address); continue; }
                DecompileResults result = decompiler.decompileFunction(function, 45, monitor);
                boolean ok = result.decompileCompleted() && result.getDecompiledFunction() != null;
                if (ok) succeeded++; else failed++;
                String body = ok ? result.getDecompiledFunction().getC() : "// Decompilation failed: " + result.getErrorMessage();
                Files.writeString(new File(output, hex + ".c").toPath(), "// Candidate function, not original Swift source.\n// " + item + "\n" + body, StandardCharsets.UTF_8);
            }
        } finally { decompiler.dispose(); }
        Files.writeString(new File(output, "manifest.json").toPath(), "{\"succeeded\":" + succeeded + ",\"failed\":" + failed + ",\"targets\":" + targets.size() + "}");
        if (failed > 0 || succeeded != targets.size()) throw new RuntimeException("Incomplete decompilation: " + succeeded + "/" + targets.size());
    }
}
