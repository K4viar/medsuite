import * as React from "react";
import { useState } from "react";
import type { CalculatorAppProps } from "../../../../../registry/contracts";
import {
  CalculatorCanvas,
  CalculatorFormStatus,
  CalculatorResultNavigation,
} from "../../../../../shared/components/calculator/index";
import CalculatorInput from "./components/CalculatorInput";
import ResultDisplay from "./components/ResultDisplay";
import DateSimulator from "./components/DateSimulator";
import { useGestationalAge } from "./hooks/useGestationalAge";
import { getGestCalcReviewItems } from "./presentation";

const App: React.FC<CalculatorAppProps> = ({ meta: _meta }) => {
  const [targetDate, setTargetDate] = useState("");
  const {
    referenceDate,
    input,
    mode,
    setMode,
    dumDate,
    setDumDate,
    usgDate,
    setUsgDate,
    usgWeeks,
    setUsgWeeks,
    usgDays,
    setUsgDays,
    manualWeeks,
    setManualWeeks,
    manualDays,
    setManualDays,
    isFirstUltrasound,
    setIsFirstUltrasound,
    dumResult,
    usgResult,
    manualResult,
    clinicalResult,
    clinicalError,
    fieldErrors,
    isLoading,
  } = useGestationalAge();

  const reviewItems = getGestCalcReviewItems(
    {
      mode,
      dumDate,
      usgDate,
      usgWeeks,
      usgDays,
      manualWeeks,
      manualDays,
      isFirstUltrasound,
      referenceDate,
    },
    fieldErrors,
  );
  const reviewState = clinicalResult
    ? "current"
    : isLoading
      ? "calculating"
      : reviewItems.some((item) => item.kind === "invalid")
        ? "invalid"
        : "incomplete";

  return (
    <CalculatorCanvas>
      <CalculatorFormStatus
        state={reviewState}
        items={reviewItems}
        message={!clinicalResult && clinicalError ? clinicalError : undefined}
      />
      <CalculatorResultNavigation state={reviewState} resultId="gest-calc-result" />
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-1 items-start">
        <section className="lg:col-span-4 xl:col-span-3 space-y-1">
          <CalculatorInput
            fieldErrors={fieldErrors}
            mode={mode}
            setMode={setMode}
            dumDate={dumDate}
            setDumDate={setDumDate}
            usgDate={usgDate}
            setUsgDate={setUsgDate}
            usgWeeks={usgWeeks}
            setUsgWeeks={setUsgWeeks}
            usgDays={usgDays}
            setUsgDays={setUsgDays}
            manualWeeks={manualWeeks}
            setManualWeeks={setManualWeeks}
            manualDays={manualDays}
            setManualDays={setManualDays}
            isFirstUltrasound={isFirstUltrasound}
            setIsFirstUltrasound={setIsFirstUltrasound}
          />
        </section>

        <section
          id="gest-calc-result"
          tabIndex={-1}
          className="lg:col-span-8 xl:col-span-9 flex flex-col gap-1"
        >
          <div className="grid grid-cols-1">
            <ResultDisplay
              referenceDate={referenceDate}
              version={_meta.version}
              references={_meta.references}
              dumResult={dumResult}
              usgResult={usgResult}
              manualResult={manualResult}
              datingResult={clinicalResult}
              isLoading={isLoading}
              inputs={[
                ...(dumResult ? [{ label: "Data da Última Menstruação", value: dumDate }] : []),
                ...(usgResult
                  ? [
                      { label: "Data do USG", value: usgDate },
                      { label: "Idade gestacional no USG", value: `${usgWeeks}s ${usgDays}d` },
                      {
                        label: "Primeiro ultrassom da gestação",
                        value:
                          isFirstUltrasound === null
                            ? "Não sei"
                            : isFirstUltrasound
                              ? "Sim"
                              : "Não",
                      },
                    ]
                  : []),
                ...(manualResult
                  ? [{ label: "Idade gestacional manual", value: `${manualWeeks}s ${manualDays}d` }]
                  : []),
              ]}
              error={clinicalError}
            />
          </div>

          {clinicalResult && input && (
            <div className="animate-reveal" style={{ animationDelay: "0.3s" }}>
              <DateSimulator
                input={input}
                targetDate={targetDate}
                onTargetDateChange={setTargetDate}
              />
            </div>
          )}
        </section>
      </div>
    </CalculatorCanvas>
  );
};

export default App;
