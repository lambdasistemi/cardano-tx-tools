{- |
Module      : Cardano.Tx.HelpWithoutUtf8Spec
Description : Programs print their help where the locale has no UTF-8

The programs are located through @TX_GRAPH_EXE@ and @TX_FETCH_EXE@, or
on @PATH@. The output is read as bytes, so that the locale of the test
process plays no part.
-}
module Cardano.Tx.HelpWithoutUtf8Spec (spec) where

import Data.ByteString.Char8 qualified as BS8
import System.Directory (findExecutable)
import System.Environment (lookupEnv)
import System.Exit (ExitCode (..))
import System.Process (
    CreateProcess (env, std_err, std_out),
    StdStream (CreatePipe),
    proc,
    waitForProcess,
    withCreateProcess,
 )
import Test.Hspec (
    Spec,
    describe,
    expectationFailure,
    it,
    pendingWith,
    shouldBe,
    shouldSatisfy,
 )

spec :: Spec
spec = describe "help where the locale has no UTF-8" $ do
    it "tx-graph --help prints with LANG=C" $
        helpOf "tx-graph" "TX_GRAPH_EXE"
    it "tx-fetch --help prints with LANG=C" $
        helpOf "tx-fetch" "TX_FETCH_EXE"

-- | Run the program the variable names, or the one of that name on @PATH@.
helpOf :: String -> String -> IO ()
helpOf name variable = do
    set <- lookupEnv variable
    found <- maybe (findExecutable name) (pure . Just) set
    case found of
        Nothing ->
            pendingWith (variable <> " unset, " <> name <> " not on PATH")
        Just exe -> helpWithAsciiLocale exe

helpWithAsciiLocale :: FilePath -> IO ()
helpWithAsciiLocale exe =
    withCreateProcess
        (proc exe ["--help"])
            { env = Just [("LANG", "C")]
            , std_out = CreatePipe
            , std_err = CreatePipe
            }
        $ \_ mOut mErr process ->
            case (mOut, mErr) of
                (Just out, Just err) -> do
                    printed <- BS8.hGetContents out
                    complaint <- BS8.hGetContents err
                    code <- waitForProcess process
                    BS8.unpack complaint `shouldBe` ""
                    code `shouldBe` ExitSuccess
                    printed `shouldSatisfy` BS8.isInfixOf "Usage:"
                _ -> expectationFailure "no pipes to the program"
